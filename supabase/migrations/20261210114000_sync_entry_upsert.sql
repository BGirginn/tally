BEGIN;
SET LOCAL ROLE tally_data_owner;

ALTER TABLE app_data.entries ADD COLUMN time_origin text
  CHECK (time_origin IN ('selected', 'device', 'legacy_assumed'));

CREATE FUNCTION app_private.sync_json_fields(body jsonb, required text[], optional text[] DEFAULT '{}')
RETURNS boolean
LANGUAGE sql IMMUTABLE SET search_path = ''
AS $$
  SELECT CASE WHEN jsonb_typeof(body) = 'object'
    THEN body ?& required AND body - (required || optional) = '{}'::jsonb
    ELSE false END;
$$;

CREATE FUNCTION app_private.sync_instant(raw text)
RETURNS timestamptz
LANGUAGE plpgsql STABLE STRICT SET search_path = ''
AS $$
BEGIN
  IF raw !~* '^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}([.][0-9]{1,6})?(Z|[+-][0-9]{2}:[0-9]{2})$' THEN
    RAISE EXCEPTION 'An exact timestamp with offset is required' USING ERRCODE = '22023';
  END IF;
  RETURN raw::timestamptz;
END;
$$;

CREATE FUNCTION app_private.sync_entry_values(body jsonb)
RETURNS TABLE (
  metric_id uuid, kind app_data.metric_kind, value_num numeric,
  value_bool boolean, value_text text, value_at timestamptz
)
LANGUAGE plpgsql STABLE SET search_path = ''
AS $$
DECLARE
  item jsonb;
  raw text;
  value_type text;
BEGIN
  IF jsonb_typeof(body) IS DISTINCT FROM 'array' THEN
    RAISE EXCEPTION 'Entry values must be an array' USING ERRCODE = '22023';
  END IF;
  IF jsonb_array_length(body) NOT BETWEEN 1 AND 16 THEN
    RAISE EXCEPTION 'Entry requires 1 to 16 values' USING ERRCODE = '22023';
  END IF;

  FOR item IN SELECT value FROM jsonb_array_elements(body) LOOP
    IF NOT app_private.sync_json_fields(item, ARRAY['metric_id', 'type', 'value']) THEN
      RAISE EXCEPTION 'Invalid entry value fields' USING ERRCODE = '22023';
    END IF;
    metric_id := (item->>'metric_id')::uuid;
    kind := (item->>'type')::app_data.metric_kind;
    raw := item->>'value';
    value_type := jsonb_typeof(item->'value');
    IF metric_id IS NULL OR kind IS NULL OR raw IS NULL
      OR (kind = 'boolean' AND value_type <> 'boolean')
      OR (kind <> 'boolean' AND value_type <> 'string') THEN
      RAISE EXCEPTION 'Invalid metric value type' USING ERRCODE = '22023';
    END IF;

    value_num := NULL;
    value_bool := NULL;
    value_text := NULL;
    value_at := NULL;
    CASE kind
      WHEN 'boolean' THEN value_bool := raw::boolean;
      WHEN 'category', 'text' THEN value_text := raw;
      WHEN 'datetime' THEN value_at := app_private.sync_instant(raw);
      ELSE
        IF raw !~ '^-?(0|[1-9][0-9]{0,17})([.][0-9]{1,9})?$'
          OR (kind <> 'number' AND left(raw, 1) = '-')
          OR (kind = 'counter' AND strpos(raw, '.') > 0)
          OR (kind = 'duration' AND length(split_part(raw, '.', 2)) > 3) THEN
          RAISE EXCEPTION 'Invalid numeric metric value' USING ERRCODE = '22023';
        END IF;
        value_num := raw::numeric;
    END CASE;
    RETURN NEXT;
  END LOOP;
END;
$$;

CREATE FUNCTION app_private.sync_timer_segments(body jsonb)
RETURNS TABLE (ordinal integer, started_at timestamptz, ended_at timestamptz, elapsed_ms integer)
LANGUAGE plpgsql STABLE SET search_path = ''
AS $$
DECLARE
  item jsonb;
  previous_end timestamptz;
  elapsed numeric;
BEGIN
  IF jsonb_typeof(body) IS DISTINCT FROM 'array' THEN
    RAISE EXCEPTION 'Timer segments must be an array' USING ERRCODE = '22023';
  END IF;
  IF jsonb_array_length(body) NOT BETWEEN 1 AND 100 THEN
    RAISE EXCEPTION 'Timer requires 1 to 100 segments' USING ERRCODE = '22023';
  END IF;

  ordinal := 0;
  FOR item IN SELECT value FROM jsonb_array_elements(body) LOOP
    IF NOT app_private.sync_json_fields(item, ARRAY['started_at', 'ended_at', 'elapsed_ms'])
      OR jsonb_typeof(item->'elapsed_ms') <> 'number' THEN
      RAISE EXCEPTION 'Invalid timer segment fields' USING ERRCODE = '22023';
    END IF;
    started_at := app_private.sync_instant(item->>'started_at');
    ended_at := app_private.sync_instant(item->>'ended_at');
    elapsed := (item->>'elapsed_ms')::numeric;
    IF started_at IS NULL OR ended_at IS NULL OR ended_at <= started_at
      OR started_at < previous_end OR elapsed <> trunc(elapsed) OR elapsed NOT BETWEEN 1 AND 86400000 THEN
      RAISE EXCEPTION 'Invalid timer segment' USING ERRCODE = '22023';
    END IF;
    elapsed_ms := elapsed::integer;
    RETURN NEXT;
    ordinal := ordinal + 1;
    previous_end := ended_at;
  END LOOP;
END;
$$;

-- Caller holds the account head and any affected group rows.
CREATE FUNCTION app_private.write_sync_entry(
  principal uuid, prior app_data.entries, target_tracker uuid, target_entry uuid, body jsonb
)
RETURNS bigint
LANGUAGE plpgsql SET search_path = ''
AS $$
DECLARE
  schema_version integer;
  occurred timestamptz;
  local_day date;
  zone_name text;
  offset_value numeric;
  new_origin text;
  new_source app_data.entry_source;
  new_trust smallint := 1;
  expected_values integer;
  written_values integer;
  next_revision bigint;
BEGIN
  IF NOT app_private.sync_json_fields(body,
      ARRAY['id', 'tracker_id', 'occurred_at', 'timezone', 'utc_offset_minutes', 'local_date', 'values', 'capture_mode'],
      ARRAY['segments', 'note', 'time_origin'])
    OR coalesce(body->>'capture_mode', '') NOT IN ('manual', 'timer')
    OR ((body->>'capture_mode' = 'timer') <> (body ? 'segments'))
    OR (body ? 'note' AND jsonb_typeof(body->'note') <> 'string')
    OR (body ? 'time_origin' AND coalesce(body->>'time_origin', '') NOT IN ('selected', 'device', 'legacy_assumed'))
    OR jsonb_typeof(body->'utc_offset_minutes') <> 'number'
    OR coalesce(body->>'local_date', '') !~ '^[0-9]{4}-[0-9]{2}-[0-9]{2}$' THEN
    RAISE EXCEPTION 'Invalid entry fields' USING ERRCODE = '22023';
  END IF;

  SELECT t.version INTO schema_version FROM app_data.trackers t
  WHERE t.id = target_tracker AND t.owner_user_id = principal AND t.scope = 'user'
    AND (prior.id IS NOT NULL OR t.archived_at IS NULL)
  FOR NO KEY UPDATE;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Tracker is unavailable' USING ERRCODE = 'PT404';
  END IF;
  schema_version := coalesce(prior.tracker_version, schema_version);

  occurred := app_private.sync_instant(body->>'occurred_at');
  local_day := (body->>'local_date')::date;
  zone_name := body->>'timezone';
  offset_value := (body->>'utc_offset_minutes')::numeric;
  new_origin := coalesce(body->>'time_origin', prior.time_origin);
  new_source := (body->>'capture_mode')::app_data.entry_source;
  IF occurred IS NULL OR NOT coalesce(app_private.is_timezone_name(zone_name), false)
    OR offset_value <> trunc(offset_value) OR offset_value NOT BETWEEN -840 AND 840 THEN
    RAISE EXCEPTION 'Invalid entry calendar fields' USING ERRCODE = '22023';
  END IF;
  IF ROW(occurred, zone_name, offset_value) IS DISTINCT FROM ROW(prior.occurred_at, prior.tz, prior.utc_offset_minutes::numeric)
    AND extract(epoch FROM (occurred AT TIME ZONE zone_name) - (occurred AT TIME ZONE 'UTC')) <> offset_value * 60 THEN
    RAISE EXCEPTION 'Entry offset does not match the calendar zone' USING ERRCODE = '22023';
  END IF;
  IF prior.id IS NOT NULL AND (prior.tracker_id <> target_tracker OR prior.source <> new_source) THEN
    RAISE EXCEPTION 'Entry tracker and capture mode are immutable' USING ERRCODE = 'PT422';
  END IF;

  IF new_source = 'timer' THEN
    WITH incoming AS MATERIALIZED (SELECT * FROM app_private.sync_timer_segments(body->'segments')),
    stored AS (
      SELECT t.ordinal, t.started_at, t.ended_at, t.elapsed_ms FROM app_data.timer_segments t
      WHERE (t.user_id, t.entry_id) = (principal, target_entry)
    )
    SELECT CASE WHEN bool_and(app_private.timer_segment_is_consistent(i.started_at, i.ended_at, i.elapsed_ms))
      AND (SELECT count(*) = 1 AND bool_and(v.value_num * 1000 = (SELECT sum(elapsed_ms) FROM incoming))
           FROM app_private.sync_entry_values(body->'values') v WHERE v.kind = 'duration')
      AND (prior.id IS NULL OR (
        prior.trust = 2 AND NOT EXISTS (TABLE incoming EXCEPT TABLE stored)
        AND NOT EXISTS (TABLE stored EXCEPT TABLE incoming)
      )) THEN 2 ELSE 1 END
    INTO new_trust FROM incoming i;
  END IF;

  IF prior.id IS NULL THEN
    INSERT INTO app_data.entries (user_id, id, tracker_id, tracker_version, occurred_at, tz,
      utc_offset_minutes, local_date, source, trust, note, time_origin)
    VALUES (principal, target_entry, target_tracker, schema_version, occurred, zone_name,
      offset_value::integer, local_day, new_source, new_trust, body->>'note', new_origin)
    RETURNING revision INTO next_revision;
  ELSE
    UPDATE app_data.entries e SET occurred_at = occurred, tz = zone_name, utc_offset_minutes = offset_value::integer,
      local_date = local_day, trust = new_trust, note = body->>'note', time_origin = new_origin,
      revision = prior.revision + 1, edited_at = statement_timestamp(), updated_at = statement_timestamp()
    WHERE (e.user_id, e.id) = (principal, target_entry)
    RETURNING revision INTO next_revision;
  END IF;

  INSERT INTO app_data.entry_values AS existing (
    user_id, entry_id, tracker_id, metric_id, metric_revision, kind, value_num, value_bool, value_text, value_at
  )
  SELECT principal, target_entry, target_tracker, v.metric_id, definition.revision, v.kind,
         v.value_num, v.value_bool, v.value_text, v.value_at
  FROM app_private.sync_entry_values(body->'values') v
  JOIN LATERAL (
    SELECT r.revision FROM app_data.metric_revisions r
    WHERE r.tracker_id = target_tracker AND r.metric_id = v.metric_id AND r.tracker_version <= schema_version
    ORDER BY r.tracker_version DESC, r.revision DESC LIMIT 1
  ) definition ON true
  ON CONFLICT (user_id, entry_id, metric_id) DO UPDATE SET
    value_num = EXCLUDED.value_num, value_bool = EXCLUDED.value_bool,
    value_text = EXCLUDED.value_text, value_at = EXCLUDED.value_at;
  GET DIAGNOSTICS written_values = ROW_COUNT;
  expected_values := jsonb_array_length(body->'values');
  IF written_values <> expected_values THEN
    RAISE EXCEPTION 'Entry metric is absent from the saved definition' USING ERRCODE = 'PT423';
  END IF;
  DELETE FROM app_data.entry_values v
  WHERE (v.user_id, v.entry_id) = (principal, target_entry)
    AND NOT EXISTS (SELECT 1 FROM jsonb_array_elements(body->'values') AS item
      WHERE (item->>'metric_id')::uuid = v.metric_id);

  IF new_source = 'timer' THEN
    INSERT INTO app_data.timer_segments (user_id, entry_id, ordinal, started_at, ended_at, elapsed_ms)
    SELECT principal, target_entry, s.ordinal, s.started_at, s.ended_at, s.elapsed_ms
    FROM app_private.sync_timer_segments(body->'segments') s
    ON CONFLICT (user_id, entry_id, ordinal) DO UPDATE SET started_at = EXCLUDED.started_at,
      ended_at = EXCLUDED.ended_at, elapsed_ms = EXCLUDED.elapsed_ms;
    DELETE FROM app_data.timer_segments s WHERE (s.user_id, s.entry_id) = (principal, target_entry)
      AND s.ordinal >= jsonb_array_length(body->'segments');
  END IF;
  RETURN next_revision;
END;
$$;

CREATE FUNCTION app_private.upsert_entry_sync(
  device_id uuid, operation_id uuid, base_revision bigint, dependencies uuid[], body jsonb
)
RETURNS jsonb
LANGUAGE plpgsql SET search_path = ''
AS $$
DECLARE
  principal uuid := app_private.require_sync_device(device_id);
  target_entry uuid := (body->>'id')::uuid;
  target_tracker uuid;
  request_body jsonb;
  prior app_data.entries%ROWTYPE;
  group_plan uuid[];
  prior_result jsonb;
  outcome app_private.sync_receipt_status := 'applied';
  outcome_revision bigint;
  outcome_code text;
BEGIN
  IF operation_id IS NULL OR target_entry IS NULL OR base_revision IS NULL OR base_revision < 0
    OR dependencies IS NULL OR cardinality(dependencies) > 16
    OR coalesce(array_ndims(dependencies), 1) <> 1 OR array_position(dependencies, NULL) IS NOT NULL
    OR operation_id = ANY(dependencies) THEN
    RAISE EXCEPTION 'Invalid entry upsert mutation' USING ERRCODE = '22023';
  END IF;
  request_body := jsonb_build_object('entity_type', 'entry', 'operation', 'upsert', 'record', body,
    'mutation_id', operation_id, 'base_revision', base_revision::text, 'depends_on', dependencies);

  SELECT coalesce(array_agg(DISTINCT s.group_id ORDER BY s.group_id), ARRAY[]::uuid[]) INTO group_plan
  FROM app_data.entry_shares s
  WHERE (s.user_id, s.entry_id) = (principal, target_entry) AND s.revoked_at IS NULL;
  PERFORM 1 FROM app_data.groups g WHERE g.id = ANY(group_plan) ORDER BY g.id FOR UPDATE;
  prior_result := app_private.sync_mutation_receipt(device_id, operation_id, request_body);
  IF prior_result IS NOT NULL THEN
    RETURN prior_result;
  END IF;
  IF EXISTS (
    SELECT 1 FROM unnest(dependencies) d(id)
    WHERE NOT EXISTS (SELECT 1 FROM app_private.sync_receipts r
      WHERE (r.user_id, r.mutation_id) = (principal, d.id) AND r.status = 'applied')
  ) THEN
    RETURN jsonb_build_object('status', 'deferred', 'mutation_id', operation_id,
      'entity_id', target_entry, 'code', 'dependency_pending');
  END IF;

  PERFORM app_private.charge_sync_mutation();
  SELECT e.* INTO prior FROM app_data.entries e
  WHERE (e.user_id, e.id) = (principal, target_entry) FOR NO KEY UPDATE;

  IF (prior.id IS NULL AND base_revision <> 0) OR (prior.id IS NOT NULL
    AND (prior.deleted_at IS NOT NULL OR prior.revision <> base_revision)) THEN
    outcome := 'conflict';
    outcome_revision := coalesce(prior.revision, 0);
    outcome_code := 'version_conflict';
  ELSIF prior.id IS NULL AND EXISTS (
    SELECT 1 FROM app_private.entity_graveyard x
    WHERE (x.user_id, x.entity_kind, x.entity_id) = (principal, 'entry', target_entry)
  ) THEN
    outcome := 'rejected';
    outcome_code := 'not_found';
  ELSE
    IF EXISTS (
      SELECT 1 FROM app_data.entry_shares s WHERE (s.user_id, s.entry_id) = (principal, target_entry)
        AND s.revoked_at IS NULL AND NOT (s.group_id = ANY(group_plan))
    ) THEN
      RAISE EXCEPTION 'Entry share scope changed, retry transaction' USING ERRCODE = '40001';
    END IF;

    BEGIN
      target_tracker := (body->>'tracker_id')::uuid;
      SET CONSTRAINTS app_data.entry_payload_check, app_data.entry_value_payload_check,
        app_data.timer_segment_payload_check DEFERRED;
      outcome_revision := app_private.write_sync_entry(principal, prior, target_tracker, target_entry, body);
      SET CONSTRAINTS app_data.entry_payload_check, app_data.entry_value_payload_check,
        app_data.timer_segment_payload_check IMMEDIATE;
      SET CONSTRAINTS app_data.entry_payload_check, app_data.entry_value_payload_check,
        app_data.timer_segment_payload_check DEFERRED;

      UPDATE app_data.entry_shares s SET revoked_at = clock_timestamp()
      WHERE (s.user_id, s.entry_id) = (principal, target_entry) AND s.revoked_at IS NULL
        AND NOT EXISTS (SELECT 1 FROM app_data.share_metric_bindings b WHERE b.share_id = s.id);
      UPDATE app_data.groups g SET access_epoch = access_epoch + 1 WHERE g.id = ANY(group_plan);
      PERFORM app_private.append_sync_entity_change('entry', target_entry, 'upsert', outcome_revision);
    EXCEPTION
      WHEN SQLSTATE 'PT404' OR SQLSTATE 'PT423' OR SQLSTATE 'PT422'
        OR invalid_text_representation OR invalid_parameter_value OR invalid_datetime_format
        OR datetime_field_overflow OR numeric_value_out_of_range
        OR check_violation OR foreign_key_violation OR cardinality_violation THEN
        outcome := 'rejected';
        outcome_revision := NULL;
        outcome_code := CASE SQLSTATE WHEN 'PT404' THEN 'not_found'
          WHEN 'PT423' THEN 'definition_changed' ELSE 'validation_failed' END;
    END;
  END IF;

  PERFORM app_private.record_sync_receipt(device_id, operation_id, request_body, outcome,
    target_entry, outcome_revision, outcome_code);
  RETURN app_private.sync_mutation_receipt(device_id, operation_id, request_body);
END;
$$;

RESET ROLE;
COMMIT;
