BEGIN;

-- P08 versioned MVP templates seed (8 templates at revision 1, idempotent).
INSERT INTO app_data.tracker_templates (id, revision, key)
VALUES
  ('00000000-0000-4000-9000-000000000001', 1, 'study'),
  ('00000000-0000-4000-9000-000000000002', 1, 'running'),
  ('00000000-0000-4000-9000-000000000003', 1, 'workout'),
  ('00000000-0000-4000-9000-000000000004', 1, 'reading'),
  ('00000000-0000-4000-9000-000000000005', 1, 'language'),
  ('00000000-0000-4000-9000-000000000006', 1, 'water'),
  ('00000000-0000-4000-9000-000000000007', 1, 'nutrition'),
  ('00000000-0000-4000-9000-000000000008', 1, 'body_weight')
ON CONFLICT (id, revision) DO NOTHING;

SET LOCAL ROLE tally_data_owner;

-- Push token registry (device-scoped, hashed tokens only, owner-only RLS).
CREATE TABLE app_data.push_tokens (
  user_id uuid NOT NULL REFERENCES app_data.profiles (id) ON DELETE CASCADE,
  device_id uuid NOT NULL,
  platform text NOT NULL CHECK (platform IN ('ios', 'android')),
  token_hash bytea NOT NULL CHECK (octet_length(token_hash) = 32),
  rotated_at timestamptz NOT NULL DEFAULT now(),
  revoked_at timestamptz,
  PRIMARY KEY (user_id, device_id)
);

CREATE TABLE app_data.notification_preferences (
  user_id uuid PRIMARY KEY REFERENCES app_data.profiles (id) ON DELETE CASCADE,
  weekly_digest boolean NOT NULL DEFAULT true,
  gentle_nudges boolean NOT NULL DEFAULT true,
  challenge_updates boolean NOT NULL DEFAULT true,
  quiet_start_hour smallint NOT NULL DEFAULT 22 CHECK (quiet_start_hour BETWEEN 0 AND 23),
  quiet_end_hour smallint NOT NULL DEFAULT 8 CHECK (quiet_end_hour BETWEEN 0 AND 23),
  updated_at timestamptz NOT NULL DEFAULT now()
);

ALTER TABLE app_data.push_tokens ENABLE ROW LEVEL SECURITY;
ALTER TABLE app_data.push_tokens FORCE ROW LEVEL SECURITY;
ALTER TABLE app_data.notification_preferences ENABLE ROW LEVEL SECURITY;
ALTER TABLE app_data.notification_preferences FORCE ROW LEVEL SECURITY;

GRANT SELECT ON app_data.push_tokens, app_data.notification_preferences TO authenticated;

RESET ROLE;

CREATE POLICY push_tokens_owner_only ON app_data.push_tokens
  FOR SELECT TO authenticated USING (user_id = (SELECT auth.uid()));
CREATE POLICY push_tokens_data_owner_all ON app_data.push_tokens
  FOR ALL TO tally_data_owner USING (true) WITH CHECK (true);

CREATE POLICY notification_preferences_owner_only ON app_data.notification_preferences
  FOR SELECT TO authenticated USING (user_id = (SELECT auth.uid()));
CREATE POLICY notification_preferences_data_owner_all ON app_data.notification_preferences
  FOR ALL TO tally_data_owner USING (true) WITH CHECK (true);

GRANT USAGE, CREATE ON SCHEMA tally_api TO tally_data_owner;
SET LOCAL ROLE tally_data_owner;

CREATE FUNCTION tally_api.push_register_token_v1(
  target_device_id uuid,
  target_platform text,
  token_sha256 bytea
)
RETURNS void
LANGUAGE plpgsql SECURITY DEFINER SET search_path = ''
AS $$
DECLARE
  principal uuid := app_private.sync_principal();
BEGIN
  IF NOT EXISTS (SELECT 1 FROM app_data.profiles WHERE id = principal AND deleted_at IS NULL) THEN
    RAISE EXCEPTION 'Active profile required' USING ERRCODE = '42501';
  END IF;
  IF target_device_id IS NULL OR target_platform NOT IN ('ios', 'android')
     OR token_sha256 IS NULL OR octet_length(token_sha256) <> 32 THEN
    RAISE EXCEPTION 'Invalid push registration parameters' USING ERRCODE = '22023';
  END IF;

  INSERT INTO app_data.push_tokens (user_id, device_id, platform, token_hash, rotated_at, revoked_at)
  VALUES (principal, target_device_id, target_platform, token_sha256, pg_catalog.clock_timestamp(), NULL)
  ON CONFLICT (user_id, device_id) DO UPDATE
  SET platform = EXCLUDED.platform,
      token_hash = EXCLUDED.token_hash,
      rotated_at = EXCLUDED.rotated_at,
      revoked_at = NULL;
END;
$$;

CREATE FUNCTION tally_api.push_revoke_device_tokens_v1(target_device_id uuid)
RETURNS void
LANGUAGE plpgsql SECURITY DEFINER SET search_path = ''
AS $$
DECLARE
  principal uuid := app_private.sync_principal();
BEGIN
  IF principal IS NULL OR target_device_id IS NULL THEN
    RAISE EXCEPTION 'Device identity required' USING ERRCODE = '22023';
  END IF;
  UPDATE app_data.push_tokens
  SET revoked_at = pg_catalog.clock_timestamp()
  WHERE user_id = principal AND device_id = target_device_id;
END;
$$;

CREATE FUNCTION tally_api.notification_preferences_upsert_v1(
  p_weekly_digest boolean,
  p_gentle_nudges boolean,
  p_challenge_updates boolean,
  p_quiet_start smallint DEFAULT 22,
  p_quiet_end smallint DEFAULT 8
)
RETURNS void
LANGUAGE plpgsql SECURITY DEFINER SET search_path = ''
AS $$
DECLARE
  principal uuid := app_private.sync_principal();
BEGIN
  IF NOT EXISTS (SELECT 1 FROM app_data.profiles WHERE id = principal AND deleted_at IS NULL) THEN
    RAISE EXCEPTION 'Active profile required' USING ERRCODE = '42501';
  END IF;
  IF p_quiet_start NOT BETWEEN 0 AND 23 THEN
    RAISE EXCEPTION 'Invalid quiet hour range' USING ERRCODE = '22023';
  END IF;

  INSERT INTO app_data.notification_preferences (
    user_id, weekly_digest, gentle_nudges, challenge_updates, quiet_start_hour, quiet_end_hour, updated_at
  )
  VALUES (
    principal,
    coalesce(p_weekly_digest, true),
    coalesce(p_gentle_nudges, true),
    coalesce(p_challenge_updates, true),
    p_quiet_start,
    p_quiet_end,
    pg_catalog.clock_timestamp()
  )
  ON CONFLICT (user_id) DO UPDATE
  SET weekly_digest = EXCLUDED.weekly_digest,
      gentle_nudges = EXCLUDED.gentle_nudges,
      challenge_updates = EXCLUDED.challenge_updates,
      quiet_start_hour = EXCLUDED.quiet_start_hour,
      quiet_end_hour = EXCLUDED.quiet_end_hour,
      updated_at = EXCLUDED.updated_at;
END;
$$;

CREATE FUNCTION tally_api.group_transfer_ownership_v1(
  target_group_id uuid,
  recipient_user_id uuid
)
RETURNS void
LANGUAGE sql SECURITY DEFINER SET search_path = ''
AS $$
  SELECT app_private.transfer_group_owner(target_group_id, recipient_user_id);
$$;

CREATE FUNCTION tally_api.group_update_member_role_v1(
  target_group_id uuid,
  target_user_id uuid,
  new_role text
)
RETURNS void
LANGUAGE plpgsql SECURITY DEFINER SET search_path = ''
AS $$
DECLARE
  principal uuid := app_private.sync_principal();
BEGIN
  IF new_role IS NULL OR new_role NOT IN ('admin', 'member') THEN
    RAISE EXCEPTION 'Role must be admin or member' USING ERRCODE = '22023';
  END IF;
  IF NOT EXISTS (
    SELECT 1 FROM app_data.groups g
    WHERE g.id = target_group_id AND g.owner_user_id = principal
  ) THEN
    RAISE EXCEPTION 'Group owner required' USING ERRCODE = '42501';
  END IF;
  IF target_user_id IS NULL OR target_user_id = principal THEN
    RAISE EXCEPTION 'Target another active member' USING ERRCODE = '22023';
  END IF;
  UPDATE app_data.memberships
  SET role = new_role::app_data.group_role
  WHERE group_id = target_group_id AND user_id = target_user_id AND status = 'active';
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Active member required' USING ERRCODE = '22023';
  END IF;
END;
$$;

REVOKE ALL ON FUNCTION
  tally_api.push_register_token_v1(uuid, text, bytea),
  tally_api.push_revoke_device_tokens_v1(uuid),
  tally_api.notification_preferences_upsert_v1(boolean, boolean, boolean, smallint, smallint),
  tally_api.group_transfer_ownership_v1(uuid, uuid),
  tally_api.group_update_member_role_v1(uuid, uuid, text)
FROM PUBLIC;

GRANT EXECUTE ON FUNCTION
  tally_api.push_register_token_v1(uuid, text, bytea),
  tally_api.push_revoke_device_tokens_v1(uuid),
  tally_api.notification_preferences_upsert_v1(boolean, boolean, boolean, smallint, smallint),
  tally_api.group_transfer_ownership_v1(uuid, uuid),
  tally_api.group_update_member_role_v1(uuid, uuid, text)
TO authenticated;

RESET ROLE;
REVOKE CREATE ON SCHEMA tally_api FROM tally_data_owner;
NOTIFY pgrst, 'reload schema';
COMMIT;
