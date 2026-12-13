BEGIN;
SET LOCAL ROLE tally_data_owner;

-- Closed-group scheduled events without location fields (Screen #16 / PR-035).
CREATE TABLE app_data.group_events (
  id uuid PRIMARY KEY DEFAULT pg_catalog.gen_random_uuid(),
  group_id uuid NOT NULL REFERENCES app_data.groups (id) ON DELETE CASCADE,
  title text NOT NULL CHECK (char_length(btrim(title)) BETWEEN 1 AND 120),
  description text NOT NULL DEFAULT '' CHECK (char_length(description) <= 500),
  starts_at timestamptz NOT NULL CHECK (isfinite(starts_at)),
  ends_at timestamptz NOT NULL CHECK (isfinite(ends_at) AND ends_at > starts_at),
  created_by uuid NOT NULL REFERENCES app_data.profiles (id) ON DELETE CASCADE,
  cancelled_at timestamptz,
  created_at timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX group_events_group_start_idx
  ON app_data.group_events (group_id, starts_at DESC);

CREATE TABLE app_data.event_rsvps (
  event_id uuid NOT NULL REFERENCES app_data.group_events (id) ON DELETE CASCADE,
  user_id uuid NOT NULL REFERENCES app_data.profiles (id) ON DELETE CASCADE,
  responded_at timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (event_id, user_id)
);

ALTER TABLE app_data.group_events ENABLE ROW LEVEL SECURITY;
ALTER TABLE app_data.group_events FORCE ROW LEVEL SECURITY;
ALTER TABLE app_data.event_rsvps ENABLE ROW LEVEL SECURITY;
ALTER TABLE app_data.event_rsvps FORCE ROW LEVEL SECURITY;

GRANT SELECT ON app_data.group_events, app_data.event_rsvps TO authenticated;

RESET ROLE;

CREATE POLICY group_events_read_member ON app_data.group_events
  FOR SELECT TO authenticated USING (
    EXISTS (
      SELECT 1 FROM app_data.memberships m
      WHERE m.group_id = group_events.group_id
        AND m.user_id = (SELECT auth.uid())
        AND m.status = 'active'
    )
  );
CREATE POLICY group_events_owner_all ON app_data.group_events
  FOR ALL TO tally_data_owner USING (true) WITH CHECK (true);

CREATE POLICY event_rsvps_read_member ON app_data.event_rsvps
  FOR SELECT TO authenticated USING (
    EXISTS (
      SELECT 1 FROM app_data.group_events ev
      JOIN app_data.memberships m ON m.group_id = ev.group_id
      WHERE ev.id = event_rsvps.event_id
        AND m.user_id = (SELECT auth.uid())
        AND m.status = 'active'
    )
  );
CREATE POLICY event_rsvps_owner_all ON app_data.event_rsvps
  FOR ALL TO tally_data_owner USING (true) WITH CHECK (true);

GRANT USAGE, CREATE ON SCHEMA tally_api TO tally_data_owner;
SET LOCAL ROLE tally_data_owner;

CREATE FUNCTION tally_api.group_create_event_v1(
  p_group_id uuid,
  p_title text,
  p_description text,
  p_starts_at timestamptz,
  p_ends_at timestamptz
)
RETURNS uuid
LANGUAGE plpgsql SECURITY DEFINER SET search_path = ''
AS $$
DECLARE
  principal uuid := app_private.sync_principal();
  clean_title text := btrim(coalesce(p_title, ''));
  event_id uuid;
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM app_data.memberships m
    JOIN app_data.profiles p ON p.id = m.user_id
    WHERE m.group_id = p_group_id
      AND m.user_id = principal
      AND m.status = 'active'
      AND m.role IN ('owner', 'admin')
      AND p.deleted_at IS NULL
  ) THEN
    RAISE EXCEPTION 'Group admin access required' USING ERRCODE = '42501';
  END IF;

  IF char_length(clean_title) NOT BETWEEN 1 AND 120
     OR p_starts_at IS NULL OR p_ends_at IS NULL OR p_ends_at <= p_starts_at THEN
    RAISE EXCEPTION 'Invalid event parameters' USING ERRCODE = '22023';
  END IF;

  INSERT INTO app_data.group_events (
    group_id, title, description, starts_at, ends_at, created_by
  )
  VALUES (
    p_group_id,
    clean_title,
    left(btrim(coalesce(p_description, '')), 500),
    p_starts_at,
    p_ends_at,
    principal
  )
  RETURNING id INTO event_id;

  RETURN event_id;
END;
$$;

CREATE FUNCTION tally_api.group_set_rsvp_v1(
  p_event_id uuid,
  p_attending boolean
)
RETURNS boolean
LANGUAGE plpgsql SECURITY DEFINER SET search_path = ''
AS $$
DECLARE
  principal uuid := app_private.sync_principal();
  target_group uuid;
  is_cancelled boolean;
BEGIN
  SELECT ev.group_id, (ev.cancelled_at IS NOT NULL)
  INTO target_group, is_cancelled
  FROM app_data.group_events ev
  WHERE ev.id = p_event_id;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Event not found' USING ERRCODE = '22023';
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM app_data.memberships m
    JOIN app_data.profiles p ON p.id = m.user_id
    WHERE m.group_id = target_group
      AND m.user_id = principal
      AND m.status = 'active'
      AND p.deleted_at IS NULL
  ) THEN
    RAISE EXCEPTION 'Active group membership required' USING ERRCODE = '42501';
  END IF;

  IF is_cancelled AND coalesce(p_attending, true) THEN
    RAISE EXCEPTION 'Cannot RSVP to a cancelled event' USING ERRCODE = '22023';
  END IF;

  IF coalesce(p_attending, true) THEN
    INSERT INTO app_data.event_rsvps (event_id, user_id, responded_at)
    VALUES (p_event_id, principal, pg_catalog.clock_timestamp())
    ON CONFLICT (event_id, user_id) DO NOTHING;
    RETURN true;
  ELSE
    DELETE FROM app_data.event_rsvps
    WHERE event_id = p_event_id AND user_id = principal;
    RETURN false;
  END IF;
END;
$$;

CREATE FUNCTION tally_api.group_cancel_event_v1(p_event_id uuid)
RETURNS void
LANGUAGE plpgsql SECURITY DEFINER SET search_path = ''
AS $$
DECLARE
  principal uuid := app_private.sync_principal();
  target_group uuid;
BEGIN
  SELECT ev.group_id INTO target_group
  FROM app_data.group_events ev
  WHERE ev.id = p_event_id;

  IF NOT FOUND OR NOT EXISTS (
    SELECT 1 FROM app_data.memberships m
    WHERE m.group_id = target_group
      AND m.user_id = principal
      AND m.status = 'active'
      AND m.role IN ('owner', 'admin')
  ) THEN
    RAISE EXCEPTION 'Group admin access required' USING ERRCODE = '42501';
  END IF;

  UPDATE app_data.group_events
  SET cancelled_at = coalesce(cancelled_at, pg_catalog.clock_timestamp())
  WHERE id = p_event_id;
END;
$$;

CREATE FUNCTION tally_api.app_config_get_v1(
  p_platform text,
  p_channel text DEFAULT 'prod'
)
RETURNS jsonb
LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = ''
AS $$
DECLARE
  cfg app_private.app_config%ROWTYPE;
BEGIN
  IF p_platform IS NULL OR p_platform NOT IN ('ios', 'android')
     OR p_channel IS NULL OR p_channel NOT IN ('dev', 'staging', 'prod') THEN
    RAISE EXCEPTION 'Invalid platform or channel' USING ERRCODE = '22023';
  END IF;

  SELECT * INTO cfg
  FROM app_private.app_config
  WHERE platform = p_platform AND channel = p_channel;

  IF NOT FOUND THEN
    RETURN pg_catalog.jsonb_build_object(
      'api_version', 'v1',
      'protocol_version', 1,
      'min_supported_build', 1,
      'max_batch_size', 50,
      'max_pull_size', 200,
      'sync_enabled', false,
      'group_enabled', false,
      'maintenance_mode', false,
      'server_time', pg_catalog.clock_timestamp()
    );
  END IF;

  RETURN pg_catalog.jsonb_build_object(
    'api_version', 'v1',
    'protocol_version', cfg.protocol_version,
    'min_supported_build', cfg.min_supported_build,
    'max_batch_size', cfg.max_batch_size,
    'max_pull_size', cfg.max_pull_size,
    'sync_enabled', cfg.sync_enabled,
    'group_enabled', cfg.group_enabled,
    'maintenance_mode', cfg.maintenance_mode,
    'server_time', pg_catalog.clock_timestamp()
  );
END;
$$;

REVOKE ALL ON FUNCTION
  tally_api.group_create_event_v1(uuid, text, text, timestamptz, timestamptz),
  tally_api.group_set_rsvp_v1(uuid, boolean),
  tally_api.group_cancel_event_v1(uuid),
  tally_api.app_config_get_v1(text, text)
FROM PUBLIC, anon, authenticated, service_role;

GRANT EXECUTE ON FUNCTION
  tally_api.group_create_event_v1(uuid, text, text, timestamptz, timestamptz),
  tally_api.group_set_rsvp_v1(uuid, boolean),
  tally_api.group_cancel_event_v1(uuid)
TO authenticated;

GRANT EXECUTE ON FUNCTION
  tally_api.app_config_get_v1(text, text)
TO anon, authenticated;

RESET ROLE;
REVOKE CREATE ON SCHEMA tally_api FROM tally_data_owner;
NOTIFY pgrst, 'reload schema';
COMMIT;
