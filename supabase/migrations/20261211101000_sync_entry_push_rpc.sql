BEGIN;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'tally_sync_writer') THEN
    CREATE ROLE tally_sync_writer NOLOGIN NOINHERIT NOBYPASSRLS;
  ELSIF EXISTS (
    SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'tally_sync_writer'
      AND (rolcanlogin OR rolinherit OR rolbypassrls OR rolsuper
        OR rolcreatedb OR rolcreaterole OR rolreplication)
  ) THEN
    RAISE EXCEPTION 'Unexpected privileges on role tally_sync_writer';
  END IF;
END;
$$;
GRANT tally_sync_writer TO CURRENT_USER;
ALTER DEFAULT PRIVILEGES FOR ROLE tally_sync_writer REVOKE EXECUTE ON FUNCTIONS FROM PUBLIC;

GRANT USAGE, CREATE ON SCHEMA tally_api TO tally_sync_writer;
GRANT USAGE ON SCHEMA app_data, app_private TO tally_sync_writer;
GRANT SELECT (id, deleted_at), UPDATE (display_name) ON app_data.profiles TO tally_sync_writer;
GRANT SELECT, UPDATE (sealed_through_version) ON app_data.trackers TO tally_sync_writer;
GRANT SELECT ON app_data.metric_revisions, app_data.memberships, app_data.share_metric_bindings TO tally_sync_writer;
GRANT SELECT, UPDATE (access_epoch) ON app_data.groups TO tally_sync_writer;
GRANT SELECT, UPDATE (revoked_at) ON app_data.entry_shares TO tally_sync_writer;
GRANT SELECT, INSERT, UPDATE (occurred_at, tz, utc_offset_minutes, local_date, trust,
  note, time_origin, revision, edited_at, updated_at, deleted_at, children_version)
  ON app_data.entries TO tally_sync_writer;
GRANT SELECT, INSERT, DELETE, UPDATE (value_num, value_bool, value_text, value_at)
  ON app_data.entry_values TO tally_sync_writer;
GRANT SELECT, INSERT, DELETE, UPDATE (started_at, ended_at, elapsed_ms)
  ON app_data.timer_segments TO tally_sync_writer;

GRANT SELECT, INSERT, UPDATE (high_seq) ON app_private.sync_heads TO tally_sync_writer;
GRANT SELECT ON app_private.devices, app_private.app_config, app_private.sync_deployment TO tally_sync_writer;
GRANT INSERT ON app_private.sync_changes TO tally_sync_writer;
GRANT SELECT, INSERT ON app_private.sync_receipts, app_private.entity_graveyard TO tally_sync_writer;
GRANT SELECT, INSERT, UPDATE (minute_started, used) ON app_private.sync_rate_limits TO tally_sync_writer;

ALTER POLICY sync_active_profile ON app_data.profiles TO tally_sync_reader, tally_sync_writer;
ALTER POLICY sync_lock_active_profile ON app_data.profiles TO tally_sync_reader, tally_sync_writer;
ALTER POLICY sync_tracker ON app_data.trackers TO tally_sync_reader, tally_sync_writer;
ALTER POLICY sync_group ON app_data.groups TO tally_sync_reader, tally_sync_writer;
ALTER POLICY sync_member ON app_data.memberships TO tally_sync_reader, tally_sync_writer;
ALTER POLICY sync_metric_revision ON app_data.metric_revisions TO tally_sync_reader, tally_sync_writer;
ALTER POLICY sync_entry ON app_data.entries TO tally_sync_reader, tally_sync_writer;
ALTER POLICY sync_entry_value ON app_data.entry_values TO tally_sync_reader, tally_sync_writer;
ALTER POLICY sync_timer ON app_data.timer_segments TO tally_sync_reader, tally_sync_writer;
ALTER POLICY sync_share ON app_data.entry_shares TO tally_sync_reader, tally_sync_writer;
ALTER POLICY sync_binding ON app_data.share_metric_bindings TO tally_sync_reader, tally_sync_writer;
ALTER POLICY sync_own_head ON app_private.sync_heads TO tally_sync_reader, tally_sync_writer;
ALTER POLICY sync_deployment_config ON app_private.sync_deployment TO tally_sync_reader, tally_sync_writer;
ALTER POLICY sync_rollout_config ON app_private.app_config TO tally_sync_reader, tally_sync_writer;

CREATE POLICY sync_write_device_check ON app_private.devices FOR SELECT TO tally_sync_writer
  USING (user_id = (SELECT app_private.sync_principal()));
CREATE POLICY sync_write_change ON app_private.sync_changes FOR INSERT TO tally_sync_writer
  WITH CHECK (user_id = (SELECT app_private.sync_principal()));
CREATE POLICY sync_own_receipt ON app_private.sync_receipts TO tally_sync_writer
  USING (user_id = (SELECT app_private.sync_principal())) WITH CHECK (user_id = (SELECT app_private.sync_principal()));
CREATE POLICY sync_own_rate ON app_private.sync_rate_limits TO tally_sync_writer
  USING (user_id = (SELECT app_private.sync_principal())) WITH CHECK (user_id = (SELECT app_private.sync_principal()));
CREATE POLICY sync_own_graveyard ON app_private.entity_graveyard TO tally_sync_writer
  USING (user_id = (SELECT app_private.sync_principal())) WITH CHECK (user_id = (SELECT app_private.sync_principal()));
CREATE POLICY sync_lock_tracker ON app_data.trackers FOR UPDATE TO tally_sync_writer
  USING (owner_user_id = (SELECT app_private.sync_principal()))
  WITH CHECK (owner_user_id = (SELECT app_private.sync_principal()));
CREATE POLICY sync_bump_group ON app_data.groups FOR UPDATE TO tally_sync_writer
  USING (EXISTS (SELECT 1 FROM app_data.memberships m WHERE m.group_id = groups.id))
  WITH CHECK (EXISTS (SELECT 1 FROM app_data.memberships m WHERE m.group_id = groups.id));
CREATE POLICY sync_revoke_entry_share ON app_data.entry_shares FOR UPDATE TO tally_sync_writer
  USING (user_id = (SELECT app_private.sync_principal())) WITH CHECK (user_id = (SELECT app_private.sync_principal()));
CREATE POLICY sync_write_entry ON app_data.entries TO tally_sync_writer
  USING (user_id = (SELECT app_private.sync_principal())) WITH CHECK (user_id = (SELECT app_private.sync_principal()));
CREATE POLICY sync_write_entry_value ON app_data.entry_values TO tally_sync_writer
  USING (user_id = (SELECT app_private.sync_principal())) WITH CHECK (user_id = (SELECT app_private.sync_principal()));
CREATE POLICY sync_write_timer ON app_data.timer_segments TO tally_sync_writer
  USING (user_id = (SELECT app_private.sync_principal())) WITH CHECK (user_id = (SELECT app_private.sync_principal()));

SET LOCAL ROLE tally_data_owner;
CREATE TYPE app_private.sync_entry_intent AS (
  operation_id uuid,
  target_entry uuid,
  base_revision bigint,
  dependencies uuid[],
  operation text,
  body jsonb
);

CREATE FUNCTION app_private.parse_sync_entry_intent(item jsonb)
RETURNS app_private.sync_entry_intent
LANGUAGE plpgsql IMMUTABLE SET search_path = ''
AS $$
DECLARE
  intent app_private.sync_entry_intent;
BEGIN
  IF NOT app_private.sync_json_fields(item,
    ARRAY['mutation_id','record','operation','entity_type','base_revision','depends_on'])
    OR item->>'entity_type' IS DISTINCT FROM 'entry'
    OR coalesce(item->>'operation', '') NOT IN ('upsert', 'delete')
    OR jsonb_typeof(item->'base_revision') IS DISTINCT FROM 'string'
    OR item->>'base_revision' !~ '^(0|[1-9][0-9]{0,18})$'
    OR jsonb_typeof(item->'depends_on') IS DISTINCT FROM 'array'
    OR jsonb_typeof(item->'record') IS DISTINCT FROM 'object'
    OR jsonb_typeof(item->'mutation_id') IS DISTINCT FROM 'string'
    OR jsonb_typeof(item->'record'->'id') IS DISTINCT FROM 'string' THEN
    RAISE EXCEPTION 'Invalid entry mutation envelope' USING ERRCODE = 'PT422';
  END IF;
  IF jsonb_array_length(item->'depends_on') > 16 OR
    (item->>'operation' = 'delete' AND NOT app_private.sync_json_fields(item->'record', ARRAY['id'])) THEN
    RAISE EXCEPTION 'Invalid entry mutation envelope' USING ERRCODE = 'PT422';
  END IF;

  intent.operation_id := (item->>'mutation_id')::uuid;
  intent.target_entry := (item->'record'->>'id')::uuid;
  intent.base_revision := (item->>'base_revision')::bigint;
  intent.operation := item->>'operation';
  intent.body := item->'record';
  SELECT ARRAY(SELECT raw::uuid FROM jsonb_array_elements_text(item->'depends_on') AS deps(raw))
  INTO intent.dependencies;
  IF array_position(intent.dependencies, NULL) IS NOT NULL OR intent.operation_id = ANY(intent.dependencies) THEN
    RAISE EXCEPTION 'Invalid entry mutation dependency' USING ERRCODE = 'PT422';
  END IF;
  RETURN intent;
EXCEPTION WHEN invalid_text_representation OR numeric_value_out_of_range THEN
  RAISE EXCEPTION 'Invalid entry mutation envelope' USING ERRCODE = 'PT422';
END;
$$;
RESET ROLE;

GRANT EXECUTE ON FUNCTION
  app_private.sync_principal(), app_private.lock_sync_account(), app_private.require_sync_device(uuid),
  app_private.is_timezone_name(text), app_private.sync_request_hash(jsonb), app_private.canonical_sync_json(jsonb),
  app_private.sync_mutation_receipt(uuid, uuid, jsonb),
  app_private.record_sync_receipt(uuid, uuid, jsonb, app_private.sync_receipt_status, uuid, bigint, text),
  app_private.append_sync_entity_change(app_private.sync_entity_kind, uuid, app_private.sync_change_kind, bigint),
  app_private.charge_sync_mutation(), app_private.sync_json_fields(jsonb, text[], text[]),
  app_private.sync_instant(text), app_private.sync_entry_values(jsonb), app_private.sync_timer_segments(jsonb),
  app_private.timer_segment_is_consistent(timestamptz, timestamptz, integer),
  app_private.write_sync_entry(uuid, app_data.entries, uuid, uuid, jsonb),
  app_private.upsert_entry_sync(uuid, uuid, bigint, uuid[], jsonb),
  app_private.delete_entry_sync(uuid, uuid, uuid, bigint, uuid[]),
  app_private.parse_sync_entry_intent(jsonb)
TO tally_sync_writer;

SET LOCAL ROLE tally_sync_writer;

CREATE FUNCTION tally_api.sync_push_entries_v1(device_id uuid, mutations jsonb)
RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER SET search_path = ''
AS $$
DECLARE
  principal uuid := app_private.require_sync_device(device_id);
  max_items integer;
  item jsonb;
  intent app_private.sync_entry_intent;
  intents app_private.sync_entry_intent[] := '{}';
  entry_ids uuid[] := '{}';
  group_plan uuid[];
  results jsonb := '[]'::jsonb;
  result jsonb;
BEGIN
  SELECT min(cfg.max_batch_size) INTO max_items
  FROM app_private.sync_deployment d JOIN app_private.app_config cfg ON cfg.channel = d.channel
  HAVING count(*) = 2 AND bool_and(cfg.sync_enabled);
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Synchronization is unavailable' USING ERRCODE = 'PT503';
  END IF;
  IF jsonb_typeof(mutations) IS DISTINCT FROM 'array' THEN
    RAISE EXCEPTION 'Mutations must be an array' USING ERRCODE = 'PT422';
  END IF;
  IF octet_length(mutations::text) > 262144 THEN
    RAISE EXCEPTION 'Mutation batch is too large' USING ERRCODE = 'PT413';
  END IF;
  IF jsonb_array_length(mutations) NOT BETWEEN 1 AND max_items THEN
    RAISE EXCEPTION 'Mutation count is outside configured limits' USING ERRCODE = 'PT422';
  END IF;

  FOR item IN SELECT value FROM jsonb_array_elements(mutations) LOOP
    intent := app_private.parse_sync_entry_intent(item);
    intents := array_append(intents, intent);
    entry_ids := array_append(entry_ids, intent.target_entry);
  END LOOP;

  -- Lock group scopes globally before serializing the account and the entries.
  -- Share creation writes its entry, so the post-lock check catches a new scope.
  SELECT coalesce(array_agg(DISTINCT s.group_id ORDER BY s.group_id), '{}') INTO group_plan
  FROM app_data.entry_shares s
  WHERE s.user_id = principal AND s.entry_id = ANY(entry_ids) AND s.revoked_at IS NULL;
  PERFORM 1 FROM app_data.groups g WHERE g.id = ANY(group_plan) ORDER BY g.id FOR UPDATE;

  PERFORM app_private.lock_sync_account();
  PERFORM app_private.require_sync_device(device_id);
  PERFORM 1 FROM app_data.entries e WHERE e.user_id = principal AND e.id = ANY(entry_ids)
    ORDER BY e.id FOR NO KEY UPDATE;
  IF EXISTS (
    SELECT 1 FROM app_data.entry_shares s
    WHERE s.user_id = principal AND s.entry_id = ANY(entry_ids)
      AND s.revoked_at IS NULL AND NOT (s.group_id = ANY(group_plan))
  ) THEN
    RAISE EXCEPTION 'Entry share scope changed, retry transaction' USING ERRCODE = '40001';
  END IF;

  FOREACH intent IN ARRAY intents LOOP
    IF intent.operation = 'delete' THEN
      result := app_private.delete_entry_sync(device_id, intent.operation_id, intent.target_entry,
        intent.base_revision, intent.dependencies);
    ELSE
      result := app_private.upsert_entry_sync(device_id, intent.operation_id, intent.base_revision,
        intent.dependencies, intent.body);
    END IF;
    results := results || jsonb_build_array(result);
  END LOOP;

  PERFORM set_config('response.headers', '[{"Cache-Control":"private, no-store"}]', true);
  RETURN jsonb_build_object('results', results,
    'server_time', to_char(statement_timestamp() AT TIME ZONE 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS.US"Z"'));
END;
$$;

GRANT EXECUTE ON FUNCTION tally_api.sync_push_entries_v1(uuid, jsonb) TO authenticated;
RESET ROLE;
REVOKE CREATE ON SCHEMA tally_api FROM tally_sync_writer;
NOTIFY pgrst, 'reload schema';
COMMIT;
