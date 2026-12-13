BEGIN;
SET LOCAL ROLE tally_data_owner;

-- Server-side deletion ledger preserves Tombstone/erasure auditability across N/N-1/N-2 clients.
CREATE TABLE app_private.deletion_ledger (
  user_id uuid PRIMARY KEY REFERENCES app_data.profiles (id) ON DELETE CASCADE,
  requested_at timestamptz NOT NULL DEFAULT now(),
  reason text CHECK (reason IS NULL OR char_length(reason) <= 500),
  completed_at timestamptz
);

ALTER TABLE app_private.deletion_ledger ENABLE ROW LEVEL SECURITY;
ALTER TABLE app_private.deletion_ledger FORCE ROW LEVEL SECURITY;

RESET ROLE;

CREATE POLICY deletion_ledger_owner_all ON app_private.deletion_ledger
  FOR ALL TO tally_data_owner USING (true) WITH CHECK (true);

GRANT USAGE, CREATE ON SCHEMA tally_api TO tally_data_owner;
SET LOCAL ROLE tally_data_owner;

CREATE FUNCTION tally_api.tracker_upsert_v1(
  p_tracker_id uuid,
  p_name text,
  p_privacy_class text DEFAULT 'normal',
  p_archived boolean DEFAULT false,
  p_template_id uuid DEFAULT NULL,
  p_template_revision integer DEFAULT NULL
)
RETURNS uuid
LANGUAGE plpgsql SECURITY DEFINER SET search_path = ''
AS $$
DECLARE
  principal uuid := app_private.sync_principal();
  resolved_id uuid := coalesce(p_tracker_id, pg_catalog.gen_random_uuid());
  clean_name text := btrim(coalesce(p_name, ''));
  existing_owner uuid;
  existing_scope app_data.tracker_scope;
  existing_privacy text;
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM app_data.profiles WHERE id = principal AND deleted_at IS NULL
  ) THEN
    RAISE EXCEPTION 'Active profile required' USING ERRCODE = '42501';
  END IF;

  IF char_length(clean_name) NOT BETWEEN 1 AND 100 THEN
    RAISE EXCEPTION 'Tracker name must be 1..100 characters' USING ERRCODE = '22023';
  END IF;

  IF p_privacy_class IS NULL OR p_privacy_class NOT IN ('normal', 'sensitive') THEN
    RAISE EXCEPTION 'Invalid privacy_class' USING ERRCODE = '22023';
  END IF;

  SELECT t.owner_user_id, t.scope, t.privacy_class
  INTO existing_owner, existing_scope, existing_privacy
  FROM app_data.trackers t
  WHERE t.id = resolved_id;

  IF FOUND THEN
    IF existing_scope <> 'user' OR existing_owner IS DISTINCT FROM principal THEN
      RAISE EXCEPTION 'Tracker ownership required' USING ERRCODE = '42501';
    END IF;
    IF existing_privacy = 'sensitive' AND p_privacy_class <> 'sensitive' THEN
      RAISE EXCEPTION 'Sensitive tracker cannot downgrade to normal' USING ERRCODE = '22023';
    END IF;
    UPDATE app_data.trackers
    SET name = clean_name,
        privacy_class = p_privacy_class,
        archived_at = CASE WHEN coalesce(p_archived, false)
          THEN coalesce(archived_at, pg_catalog.clock_timestamp())
          ELSE NULL END,
        version = version + 1
    WHERE id = resolved_id AND owner_user_id = principal AND scope = 'user';
  ELSE
    INSERT INTO app_data.trackers (
      id, scope, owner_user_id, group_id, template_id, template_revision,
      name, privacy_class, archived_at, version
    )
    VALUES (
      resolved_id,
      'user',
      principal,
      NULL,
      p_template_id,
      p_template_revision,
      clean_name,
      p_privacy_class,
      CASE WHEN coalesce(p_archived, false) THEN pg_catalog.clock_timestamp() ELSE NULL END,
      1
    );
  END IF;

  RETURN resolved_id;
END;
$$;

CREATE FUNCTION tally_api.goal_upsert_v1(
  p_goal_id uuid,
  p_tracker_id uuid,
  p_metric_id uuid,
  p_metric_revision integer,
  p_aggregation text,
  p_comparator text,
  p_target numeric,
  p_target_max numeric DEFAULT NULL,
  p_period text DEFAULT 'day',
  p_repeats boolean DEFAULT true,
  p_starts_on date DEFAULT current_date,
  p_stops_on date DEFAULT NULL,
  p_tz text DEFAULT 'UTC',
  p_week_start smallint DEFAULT 1
)
RETURNS integer
LANGUAGE plpgsql SECURITY DEFINER SET search_path = ''
AS $$
DECLARE
  principal uuid := app_private.sync_principal();
  resolved_goal_id uuid := coalesce(p_goal_id, pg_catalog.gen_random_uuid());
  metric_kind app_data.metric_kind;
  next_rev integer;
  resolved_effective date;
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM app_data.profiles WHERE id = principal AND deleted_at IS NULL
  ) THEN
    RAISE EXCEPTION 'Active profile required' USING ERRCODE = '42501';
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM app_data.trackers t
    WHERE t.id = p_tracker_id AND t.scope = 'user' AND t.owner_user_id = principal
  ) THEN
    RAISE EXCEPTION 'User tracker ownership required' USING ERRCODE = '42501';
  END IF;

  SELECT m.kind INTO metric_kind
  FROM app_data.metrics m
  WHERE m.tracker_id = p_tracker_id AND m.id = p_metric_id;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Metric belongs to tracker' USING ERRCODE = '22023';
  END IF;

  INSERT INTO app_data.goals (id, tracker_id, scope, latest_revision, archived_at)
  VALUES (resolved_goal_id, p_tracker_id, 'user', 0, NULL)
  ON CONFLICT (id) DO NOTHING;

  SELECT g.latest_revision + 1 INTO next_rev
  FROM app_data.goals g
  WHERE g.id = resolved_goal_id AND g.tracker_id = p_tracker_id AND g.scope = 'user'
  FOR UPDATE;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Goal belongs to another tracker' USING ERRCODE = '42501';
  END IF;

  SELECT w.window_start INTO resolved_effective
  FROM app_private.goal_window(
    p_starts_on,
    p_stops_on,
    p_period::app_data.goal_period,
    coalesce(p_repeats, true),
    coalesce(p_week_start, 1),
    p_starts_on
  ) AS w;

  IF resolved_effective IS NULL THEN
    resolved_effective := p_starts_on;
  END IF;

  INSERT INTO app_data.goal_revisions (
    goal_id, tracker_id, scope, revision, metric_id, metric_revision,
    kind, aggregation, comparator, target, target_max, period, repeats,
    starts_on, stops_on, effective_on, tz, week_start
  )
  VALUES (
    resolved_goal_id,
    p_tracker_id,
    'user',
    next_rev,
    p_metric_id,
    p_metric_revision,
    metric_kind,
    p_aggregation::app_data.goal_aggregation,
    p_comparator::app_data.goal_comparator,
    p_target,
    p_target_max,
    p_period::app_data.goal_period,
    coalesce(p_repeats, true),
    p_starts_on,
    p_stops_on,
    resolved_effective,
    coalesce(nullif(btrim(p_tz), ''), 'UTC'),
    coalesce(p_week_start, 1)
  );

  RETURN next_rev;
END;
$$;

CREATE FUNCTION tally_api.entry_share_set_v1(
  p_entry_id uuid,
  p_target_tracker_id uuid,
  p_expected_epoch bigint,
  p_mapping_ids uuid[]
)
RETURNS uuid
LANGUAGE plpgsql SECURITY DEFINER SET search_path = ''
AS $$
DECLARE
  principal uuid := app_private.sync_principal();
  share_id uuid;
  target_group uuid;
BEGIN
  share_id := app_private.create_entry_share(
    p_entry_id, p_target_tracker_id, p_expected_epoch, p_mapping_ids
  );

  SELECT t.group_id INTO target_group
  FROM app_data.trackers t
  WHERE t.id = p_target_tracker_id AND t.scope = 'group';

  IF target_group IS NOT NULL THEN
    INSERT INTO app_data.feed_events (
      group_id, actor_id, event_type, source_entry_id, payload_projection
    )
    VALUES (
      target_group,
      principal,
      'entry_shared',
      p_entry_id,
      pg_catalog.jsonb_build_object(
        'share_id', share_id,
        'target_tracker_id', p_target_tracker_id
      )
    );
  END IF;

  RETURN share_id;
END;
$$;

CREATE FUNCTION tally_api.entry_share_revoke_v1(p_share_id uuid)
RETURNS void
LANGUAGE plpgsql SECURITY DEFINER SET search_path = ''
AS $$
DECLARE
  principal uuid := app_private.sync_principal();
BEGIN
  PERFORM app_private.revoke_entry_share(p_share_id);

  UPDATE app_data.feed_events
  SET revoked_at = pg_catalog.clock_timestamp()
  WHERE actor_id = principal
    AND revoked_at IS NULL
    AND payload_projection ->> 'share_id' = p_share_id::text;
END;
$$;

CREATE FUNCTION tally_api.account_request_deletion_v1(p_reason text DEFAULT NULL)
RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER SET search_path = ''
AS $$
DECLARE
  principal uuid := app_private.sync_principal();
  now_ts timestamptz := pg_catalog.clock_timestamp();
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM app_data.profiles WHERE id = principal AND deleted_at IS NULL
  ) THEN
    RAISE EXCEPTION 'Active profile required' USING ERRCODE = '42501';
  END IF;

  IF EXISTS (
    SELECT 1
    FROM app_data.memberships owner_m
    WHERE owner_m.user_id = principal
      AND owner_m.role = 'owner'
      AND owner_m.status = 'active'
      AND EXISTS (
        SELECT 1 FROM app_data.memberships other_m
        WHERE other_m.group_id = owner_m.group_id
          AND other_m.user_id <> principal
          AND other_m.status = 'active'
      )
  ) THEN
    RAISE EXCEPTION 'Transfer group ownership before deleting account' USING ERRCODE = '42501';
  END IF;

  INSERT INTO app_private.deletion_ledger (user_id, requested_at, reason, completed_at)
  VALUES (principal, now_ts, left(nullif(btrim(p_reason), ''), 500), NULL)
  ON CONFLICT (user_id) DO UPDATE
  SET requested_at = EXCLUDED.requested_at,
      reason = EXCLUDED.reason;

  UPDATE app_data.profiles
  SET deleted_at = now_ts
  WHERE id = principal AND deleted_at IS NULL;

  UPDATE app_data.push_tokens
  SET revoked_at = now_ts
  WHERE user_id = principal AND revoked_at IS NULL;

  RETURN pg_catalog.jsonb_build_object(
    'status', 'scheduled',
    'requested_at', now_ts
  );
END;
$$;

REVOKE ALL ON FUNCTION
  tally_api.tracker_upsert_v1(uuid, text, text, boolean, uuid, integer),
  tally_api.goal_upsert_v1(uuid, uuid, uuid, integer, text, text, numeric, numeric, text, boolean, date, date, text, smallint),
  tally_api.entry_share_set_v1(uuid, uuid, bigint, uuid[]),
  tally_api.entry_share_revoke_v1(uuid),
  tally_api.account_request_deletion_v1(text)
FROM PUBLIC, anon, authenticated, service_role;

GRANT EXECUTE ON FUNCTION
  tally_api.tracker_upsert_v1(uuid, text, text, boolean, uuid, integer),
  tally_api.goal_upsert_v1(uuid, uuid, uuid, integer, text, text, numeric, numeric, text, boolean, date, date, text, smallint),
  tally_api.entry_share_set_v1(uuid, uuid, bigint, uuid[]),
  tally_api.entry_share_revoke_v1(uuid),
  tally_api.account_request_deletion_v1(text)
TO authenticated;

RESET ROLE;
REVOKE CREATE ON SCHEMA tally_api FROM tally_data_owner;
NOTIFY pgrst, 'reload schema';
COMMIT;
