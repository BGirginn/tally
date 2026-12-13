BEGIN;

GRANT USAGE, CREATE ON SCHEMA tally_api TO tally_profile_writer;
GRANT EXECUTE ON FUNCTION app_private.sync_principal() TO tally_profile_writer;
GRANT UPDATE (avatar_path) ON app_data.profiles TO tally_profile_writer;

SET LOCAL ROLE tally_profile_writer;
CREATE FUNCTION tally_api.profile_upsert_v1(
  p_display_name text,
  p_tz text DEFAULT 'Europe/Istanbul',
  p_unit_system text DEFAULT 'metric',
  p_week_start smallint DEFAULT 1,
  p_locale text DEFAULT 'tr',
  p_avatar_path text DEFAULT NULL
)
RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER SET search_path = ''
AS $$
DECLARE
  principal uuid := app_private.sync_principal();
  clean_name text := btrim(coalesce(p_display_name, ''));
  clean_avatar text := nullif(btrim(coalesce(p_avatar_path, '')), '');
  r_id uuid;
  r_display_name text;
  r_avatar_path text;
  r_tz text;
  r_unit_system text;
  r_week_start smallint;
  r_locale text;
BEGIN
  IF principal IS NULL THEN
    RAISE EXCEPTION 'Sign-in required' USING ERRCODE = '42501';
  END IF;

  IF char_length(clean_name) NOT BETWEEN 1 AND 100 THEN
    RAISE EXCEPTION 'Invalid display name' USING ERRCODE = '22023';
  END IF;

  IF p_tz IS NULL OR NOT app_private.is_timezone_name(p_tz) THEN
    RAISE EXCEPTION 'Invalid timezone' USING ERRCODE = '22023';
  END IF;

  IF p_unit_system IS NULL OR p_unit_system NOT IN ('metric', 'imperial') THEN
    RAISE EXCEPTION 'Invalid unit system' USING ERRCODE = '22023';
  END IF;

  IF p_week_start IS NULL OR p_week_start NOT BETWEEN 1 AND 7 THEN
    RAISE EXCEPTION 'Invalid week_start' USING ERRCODE = '22023';
  END IF;

  IF p_locale IS NULL OR p_locale NOT IN ('tr', 'en') THEN
    RAISE EXCEPTION 'Invalid locale' USING ERRCODE = '22023';
  END IF;

  INSERT INTO app_data.profiles (
    id, display_name, tz, unit_system, week_start, locale
  )
  VALUES (
    principal, clean_name, p_tz, p_unit_system, p_week_start, p_locale
  )
  ON CONFLICT (id) DO UPDATE
  SET display_name = EXCLUDED.display_name,
      tz = EXCLUDED.tz,
      unit_system = EXCLUDED.unit_system,
      week_start = EXCLUDED.week_start,
      locale = EXCLUDED.locale
  RETURNING id, display_name, avatar_path, tz, unit_system, week_start, locale
  INTO r_id, r_display_name, r_avatar_path, r_tz, r_unit_system, r_week_start, r_locale;

  IF clean_avatar IS NOT NULL THEN
    IF clean_avatar !~ ('^' || principal::text || '/[A-Za-z0-9._-]+$') THEN
      RAISE EXCEPTION 'Invalid avatar path' USING ERRCODE = '22023';
    END IF;
    UPDATE app_data.profiles
    SET avatar_path = clean_avatar
    WHERE id = principal
    RETURNING id, display_name, avatar_path, tz, unit_system, week_start, locale
    INTO r_id, r_display_name, r_avatar_path, r_tz, r_unit_system, r_week_start, r_locale;
  END IF;

  RETURN pg_catalog.jsonb_build_object(
    'id', r_id,
    'display_name', r_display_name,
    'avatar_path', r_avatar_path,
    'tz', r_tz,
    'unit_system', r_unit_system,
    'week_start', r_week_start,
    'locale', r_locale
  );
END;
$$;
REVOKE ALL ON FUNCTION tally_api.profile_upsert_v1(text, text, text, smallint, text, text)
  FROM PUBLIC, anon, authenticated, service_role;
GRANT EXECUTE ON FUNCTION tally_api.profile_upsert_v1(text, text, text, smallint, text, text)
  TO authenticated;
RESET ROLE;
REVOKE CREATE ON SCHEMA tally_api FROM tally_profile_writer;

SET LOCAL ROLE tally_data_owner;

-- Consent ledger (purpose-separated, versioned KVKK/GDPR proofs).
CREATE TABLE app_data.user_consents (
  user_id uuid NOT NULL REFERENCES app_data.profiles (id) ON DELETE CASCADE,
  consent_key text NOT NULL CHECK (
    consent_key IN ('kvkk_core', 'analytics', 'group_projection', 'external_share', 'notifications')
  ),
  policy_version text NOT NULL CHECK (char_length(btrim(policy_version)) BETWEEN 1 AND 32),
  granted boolean NOT NULL,
  recorded_at timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (user_id, consent_key)
);

-- Daily rate-limited gentle nudges inside closed groups.
CREATE TABLE app_data.group_nudges (
  id uuid PRIMARY KEY DEFAULT pg_catalog.gen_random_uuid(),
  group_id uuid NOT NULL REFERENCES app_data.groups (id) ON DELETE CASCADE,
  sender_id uuid NOT NULL REFERENCES app_data.profiles (id) ON DELETE CASCADE,
  target_user_id uuid NOT NULL REFERENCES app_data.profiles (id) ON DELETE CASCADE,
  nudge_day_utc date NOT NULL DEFAULT ((now() AT TIME ZONE 'UTC')::date),
  created_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (group_id, target_user_id, nudge_day_utc),
  CHECK (sender_id <> target_user_id)
);

ALTER TABLE app_data.user_consents ENABLE ROW LEVEL SECURITY;
ALTER TABLE app_data.user_consents FORCE ROW LEVEL SECURITY;
ALTER TABLE app_data.group_nudges ENABLE ROW LEVEL SECURITY;
ALTER TABLE app_data.group_nudges FORCE ROW LEVEL SECURITY;

GRANT SELECT ON app_data.user_consents, app_data.group_nudges TO authenticated;

RESET ROLE;

CREATE POLICY user_consents_read_self ON app_data.user_consents
  FOR SELECT TO authenticated USING (user_id = (SELECT auth.uid()));
CREATE POLICY user_consents_owner_all ON app_data.user_consents
  FOR ALL TO tally_data_owner USING (true) WITH CHECK (true);

CREATE POLICY group_nudges_read_member ON app_data.group_nudges
  FOR SELECT TO authenticated USING (
    target_user_id = (SELECT auth.uid())
    OR EXISTS (
      SELECT 1 FROM app_data.memberships m
      WHERE m.group_id = group_nudges.group_id
        AND m.user_id = (SELECT auth.uid())
        AND m.status = 'active'
        AND m.role IN ('owner', 'admin')
    )
  );
CREATE POLICY group_nudges_owner_all ON app_data.group_nudges
  FOR ALL TO tally_data_owner USING (true) WITH CHECK (true);

-- Explicit owner RLS policies for SECURITY DEFINER tally_data_owner routines under FORCE RLS.
CREATE POLICY profiles_owner_read ON app_data.profiles
  FOR SELECT TO tally_data_owner USING (true);
CREATE POLICY profiles_owner_update ON app_data.profiles
  FOR UPDATE TO tally_data_owner USING (true) WITH CHECK (true);
CREATE POLICY groups_owner_all ON app_data.groups
  FOR ALL TO tally_data_owner USING (true) WITH CHECK (true);
CREATE POLICY memberships_owner_all ON app_data.memberships
  FOR ALL TO tally_data_owner USING (true) WITH CHECK (true);
CREATE POLICY invites_owner_all ON app_private.invites
  FOR ALL TO tally_data_owner USING (true) WITH CHECK (true);
CREATE POLICY trackers_owner_all ON app_data.trackers
  FOR ALL TO tally_data_owner USING (true) WITH CHECK (true);
CREATE POLICY metrics_owner_all ON app_data.metrics
  FOR ALL TO tally_data_owner USING (true) WITH CHECK (true);
CREATE POLICY metric_revisions_owner_all ON app_data.metric_revisions
  FOR ALL TO tally_data_owner USING (true) WITH CHECK (true);
CREATE POLICY entries_owner_all ON app_data.entries
  FOR ALL TO tally_data_owner USING (true) WITH CHECK (true);
CREATE POLICY entry_values_owner_all ON app_data.entry_values
  FOR ALL TO tally_data_owner USING (true) WITH CHECK (true);
CREATE POLICY goals_owner_all ON app_data.goals
  FOR ALL TO tally_data_owner USING (true) WITH CHECK (true);
CREATE POLICY goal_revisions_owner_all ON app_data.goal_revisions
  FOR ALL TO tally_data_owner USING (true) WITH CHECK (true);
CREATE POLICY blocks_owner_all ON app_data.blocks
  FOR ALL TO tally_data_owner USING (true) WITH CHECK (true);
CREATE POLICY blocks_read_blocker_self ON app_data.blocks
  FOR SELECT TO authenticated USING (blocker_id = (SELECT auth.uid()));
CREATE POLICY participations_owner_all ON app_data.participations
  FOR ALL TO tally_data_owner USING (true) WITH CHECK (true);
CREATE POLICY entry_shares_owner_all ON app_data.entry_shares
  FOR ALL TO tally_data_owner USING (true) WITH CHECK (true);
CREATE POLICY share_metric_bindings_owner_all ON app_data.share_metric_bindings
  FOR ALL TO tally_data_owner USING (true) WITH CHECK (true);
CREATE POLICY metric_mappings_owner_all ON app_data.metric_mappings
  FOR ALL TO tally_data_owner USING (true) WITH CHECK (true);
CREATE POLICY app_config_owner_all ON app_private.app_config
  FOR ALL TO tally_data_owner USING (true) WITH CHECK (true);
CREATE POLICY reports_owner_all ON app_private.reports
  FOR ALL TO tally_data_owner USING (true) WITH CHECK (true);

-- Refresh JWT-principal resolution in shared app_private helpers so tally_data_owner
-- SECURITY DEFINER RPCs can invoke them cleanly without needing auth schema USAGE.
SET LOCAL ROLE tally_data_owner;
CREATE OR REPLACE FUNCTION app_private.redeem_group_invite(supplied_hash bytea)
RETURNS uuid
LANGUAGE plpgsql SET search_path = ''
AS $$
DECLARE
  principal uuid := coalesce(
    (nullif(pg_catalog.current_setting('request.jwt.claims', true), '')::jsonb->>'sub')::uuid,
    (nullif(pg_catalog.current_setting('request.jwt.claim.sub', true), ''))::uuid
  );
  target_group uuid;
  invite app_private.invites%ROWTYPE;
  member_status app_data.membership_status;
BEGIN
  IF principal IS NULL THEN
    RAISE EXCEPTION 'Sign-in required' USING ERRCODE = '42501';
  END IF;

  SELECT i.group_id INTO target_group FROM app_private.invites i WHERE i.token_hash = supplied_hash;
  PERFORM 1 FROM app_data.groups WHERE id = target_group FOR UPDATE;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Invite unavailable' USING ERRCODE = '22023';
  END IF;
  SELECT * INTO invite FROM app_private.invites
    WHERE token_hash = supplied_hash AND group_id = target_group FOR UPDATE;
  IF NOT FOUND OR invite.revoked_at IS NOT NULL OR invite.expires_at <= pg_catalog.clock_timestamp() THEN
    RAISE EXCEPTION 'Invite unavailable' USING ERRCODE = '22023';
  END IF;
  PERFORM 1 FROM app_data.profiles WHERE id = principal AND deleted_at IS NULL FOR NO KEY UPDATE;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Active profile required' USING ERRCODE = '42501';
  END IF;
  SELECT status INTO member_status FROM app_data.memberships
    WHERE group_id = target_group AND user_id = principal;
  IF member_status = 'active' THEN
    RETURN target_group;
  END IF;
  IF member_status = 'removed' THEN
    RAISE EXCEPTION 'Invite unavailable' USING ERRCODE = '22023';
  END IF;

  UPDATE app_private.invites SET uses = uses + 1
  WHERE id = invite.id AND uses < max_uses AND revoked_at IS NULL
    AND expires_at > pg_catalog.clock_timestamp();
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Invite unavailable' USING ERRCODE = '22023';
  END IF;

  INSERT INTO app_data.memberships (group_id, user_id) VALUES (target_group, principal)
    ON CONFLICT (group_id, user_id) DO UPDATE
    SET status = 'active', role = 'member', leaderboard_opt_out = false;
  RETURN target_group;
END;
$$;

CREATE OR REPLACE FUNCTION app_private.transfer_group_owner(target_group uuid, recipient uuid)
RETURNS void
LANGUAGE plpgsql SET search_path = ''
AS $$
DECLARE
  principal uuid := coalesce(
    (nullif(pg_catalog.current_setting('request.jwt.claims', true), '')::jsonb->>'sub')::uuid,
    (nullif(pg_catalog.current_setting('request.jwt.claim.sub', true), ''))::uuid
  );
  current_owner uuid;
BEGIN
  IF principal IS NULL THEN
    RAISE EXCEPTION 'Sign-in required' USING ERRCODE = '42501';
  END IF;
  SELECT owner_user_id INTO current_owner
  FROM app_data.groups WHERE id = target_group FOR UPDATE;
  IF current_owner IS DISTINCT FROM principal THEN
    RAISE EXCEPTION 'Group owner required' USING ERRCODE = '42501';
  END IF;
  IF recipient IS NULL OR recipient = principal THEN
    RAISE EXCEPTION 'Choose another active member' USING ERRCODE = '22023';
  END IF;
  IF (SELECT count(*) FROM (
        SELECT id FROM app_data.profiles
        WHERE id IN (principal, recipient) AND deleted_at IS NULL
        ORDER BY id FOR NO KEY UPDATE
      ) AS active_profiles) <> 2 THEN
    RAISE EXCEPTION 'Active profiles required' USING ERRCODE = '22023';
  END IF;
  PERFORM 1 FROM app_data.memberships
    WHERE group_id = target_group AND user_id = recipient AND status = 'active'
    FOR NO KEY UPDATE;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Choose another active member' USING ERRCODE = '22023';
  END IF;

  UPDATE app_data.memberships SET role = 'member'
    WHERE group_id = target_group AND user_id = principal;
  UPDATE app_data.memberships SET role = 'owner'
    WHERE group_id = target_group AND user_id = recipient;
  UPDATE app_data.groups SET owner_user_id = recipient WHERE id = target_group;
END;
$$;

CREATE OR REPLACE FUNCTION app_private.set_user_block(peer uuid, enabled boolean)
RETURNS void
LANGUAGE plpgsql SET search_path = ''
AS $$
DECLARE
  principal uuid := coalesce(
    (nullif(pg_catalog.current_setting('request.jwt.claims', true), '')::jsonb->>'sub')::uuid,
    (nullif(pg_catalog.current_setting('request.jwt.claim.sub', true), ''))::uuid
  );
BEGIN
  IF NOT EXISTS (SELECT 1 FROM app_data.profiles WHERE id = principal AND deleted_at IS NULL) THEN
    RAISE EXCEPTION 'Active profile required' USING ERRCODE = '42501';
  END IF;
  IF peer IS NULL OR peer = principal OR enabled IS NULL THEN
    RAISE EXCEPTION 'Invalid block target or action' USING ERRCODE = '22023';
  END IF;
  IF enabled THEN
    IF NOT app_private.share_active_group(principal, peer) THEN
      RAISE EXCEPTION 'Peer is unavailable' USING ERRCODE = '42501';
    END IF;
    INSERT INTO app_data.blocks (blocker_id, blocked_id) VALUES (principal, peer)
    ON CONFLICT (blocker_id, blocked_id) DO NOTHING;
  ELSE
    DELETE FROM app_data.blocks WHERE blocker_id = principal AND blocked_id = peer;
  END IF;
END;
$$;

CREATE OR REPLACE FUNCTION app_private.submit_report(
  selected_type app_private.report_target_type,
  selected_target uuid,
  selected_reason app_private.report_reason,
  operation_id uuid
)
RETURNS uuid
LANGUAGE plpgsql SET search_path = ''
AS $$
DECLARE
  principal uuid := coalesce(
    (nullif(pg_catalog.current_setting('request.jwt.claims', true), '')::jsonb->>'sub')::uuid,
    (nullif(pg_catalog.current_setting('request.jwt.claim.sub', true), ''))::uuid
  );
  submitted app_private.reports%ROWTYPE;
BEGIN
  IF NOT EXISTS (SELECT 1 FROM app_data.profiles WHERE id = principal AND deleted_at IS NULL) THEN
    RAISE EXCEPTION 'Active profile required' USING ERRCODE = '42501';
  END IF;
  IF selected_type IS NULL OR selected_target IS NULL OR selected_reason IS NULL OR operation_id IS NULL THEN
    RAISE EXCEPTION 'Incomplete report' USING ERRCODE = '22023';
  END IF;

  SELECT * INTO submitted FROM app_private.reports
    WHERE reporter_id = principal AND request_id = operation_id;
  IF NOT FOUND THEN
    IF selected_type = 'group' THEN
      IF NOT EXISTS (SELECT 1 FROM app_data.memberships
          WHERE user_id = principal AND group_id = selected_target AND status = 'active') THEN
        RAISE EXCEPTION 'Report target is unavailable' USING ERRCODE = '42501';
      END IF;
    ELSIF selected_type = 'user' THEN
      IF selected_target = principal OR NOT app_private.share_active_group(principal, selected_target) THEN
        RAISE EXCEPTION 'Report target is unavailable' USING ERRCODE = '42501';
      END IF;
    ELSE
      RAISE EXCEPTION 'Report target is unavailable' USING ERRCODE = '42501';
    END IF;

    INSERT INTO app_private.reports (reporter_id, request_id, target_type, target_id, reason)
    VALUES (principal, operation_id, selected_type, selected_target, selected_reason)
    ON CONFLICT (reporter_id, request_id) DO NOTHING
    RETURNING * INTO submitted;
    IF NOT FOUND THEN
      SELECT * INTO STRICT submitted FROM app_private.reports
        WHERE reporter_id = principal AND request_id = operation_id;
    END IF;
  END IF;

  IF ROW(submitted.target_type, submitted.target_id, submitted.reason)
      IS DISTINCT FROM ROW(selected_type, selected_target, selected_reason) THEN
    RAISE EXCEPTION 'Report operation ID has already been used' USING ERRCODE = '23505';
  END IF;
  RETURN submitted.id;
END;
$$;

CREATE OR REPLACE FUNCTION app_private.create_entry_share(
  source_entry uuid, target_tracker uuid, expected_epoch bigint, mappings uuid[]
)
RETURNS uuid
LANGUAGE plpgsql SET search_path = ''
AS $$
DECLARE
  principal uuid := coalesce(
    (nullif(pg_catalog.current_setting('request.jwt.claims', true), '')::jsonb->>'sub')::uuid,
    (nullif(pg_catalog.current_setting('request.jwt.claim.sub', true), ''))::uuid
  );
  target_group uuid;
  source_tracker uuid;
  membership_generation bigint;
  share_id uuid;
  selected_count integer;
BEGIN
  IF principal IS NULL THEN
    RAISE EXCEPTION 'Sign-in required' USING ERRCODE = '42501';
  END IF;
  IF mappings IS NULL OR cardinality(mappings) NOT BETWEEN 1 AND 16 THEN
    RAISE EXCEPTION 'Select 1 to 16 mappings' USING ERRCODE = '22023';
  END IF;
  SELECT group_id INTO target_group FROM app_data.trackers WHERE id = target_tracker AND scope = 'group';
  PERFORM 1 FROM app_data.groups WHERE id = target_group FOR UPDATE;
  SELECT m.join_epoch INTO membership_generation
  FROM app_data.memberships m JOIN app_data.profiles p ON p.id = m.user_id
  JOIN app_data.participations participation ON participation.group_id = m.group_id
    AND participation.user_id = m.user_id
  WHERE m.group_id = target_group AND m.user_id = principal AND m.status = 'active'
    AND m.access_epoch = expected_epoch AND p.deleted_at IS NULL
    AND participation.tracker_id = target_tracker AND participation.active;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Active participation and current membership required' USING ERRCODE = '42501';
  END IF;

  SELECT tracker_id INTO source_tracker FROM app_data.entries
  WHERE user_id = principal AND id = source_entry AND deleted_at IS NULL
    AND source IN ('manual', 'timer');
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Entry is unavailable for sharing' USING ERRCODE = '22023';
  END IF;

  INSERT INTO app_data.entry_shares (user_id, entry_id, source_tracker_id, target_tracker_id, group_id, join_epoch)
  VALUES (principal, source_entry, source_tracker, target_tracker, target_group, membership_generation)
  RETURNING id INTO share_id;
  INSERT INTO app_data.share_metric_bindings
    (share_id, user_id, entry_id, target_tracker_id, mapping_id, source_metric_id, target_metric_id)
  SELECT share_id, principal, source_entry, target_tracker, m.id, m.source_metric_id, m.target_metric_id
  FROM app_private.eligible_metric_mappings m
  JOIN app_data.entry_values v ON v.metric_id = m.source_metric_id AND v.metric_revision = m.source_revision
  WHERE m.id = ANY (mappings) AND m.source_tracker_id = source_tracker AND m.target_tracker_id = target_tracker
    AND v.user_id = principal AND v.entry_id = source_entry;
  GET DIAGNOSTICS selected_count = ROW_COUNT;
  IF selected_count <> cardinality(mappings) THEN
    RAISE EXCEPTION 'Select eligible, distinct mappings from the entry' USING ERRCODE = '22023';
  END IF;
  RETURN share_id;
END;
$$;

CREATE OR REPLACE FUNCTION app_private.revoke_entry_share(selected_share uuid)
RETURNS void
LANGUAGE plpgsql SET search_path = ''
AS $$
DECLARE
  principal uuid := coalesce(
    (nullif(pg_catalog.current_setting('request.jwt.claims', true), '')::jsonb->>'sub')::uuid,
    (nullif(pg_catalog.current_setting('request.jwt.claim.sub', true), ''))::uuid
  );
BEGIN
  IF principal IS NULL THEN
    RAISE EXCEPTION 'Sign-in required' USING ERRCODE = '42501';
  END IF;
  UPDATE app_data.entry_shares SET revoked_at = pg_catalog.clock_timestamp()
  WHERE id = selected_share AND user_id = principal AND revoked_at IS NULL;
END;
$$;
RESET ROLE;

GRANT USAGE, CREATE ON SCHEMA tally_api TO tally_data_owner;
SET LOCAL ROLE tally_data_owner;

CREATE FUNCTION tally_api.consent_record_v1(
  p_consent_key text,
  p_policy_version text,
  p_granted boolean
)
RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER SET search_path = ''
AS $$
DECLARE
  principal uuid := app_private.sync_principal();
  clean_version text := btrim(coalesce(p_policy_version, ''));
  row_out app_data.user_consents%ROWTYPE;
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM app_data.profiles WHERE id = principal AND deleted_at IS NULL
  ) THEN
    RAISE EXCEPTION 'Active profile required' USING ERRCODE = '42501';
  END IF;

  IF p_consent_key IS NULL OR p_consent_key NOT IN (
    'kvkk_core', 'analytics', 'group_projection', 'external_share', 'notifications'
  ) OR char_length(clean_version) NOT BETWEEN 1 AND 32 OR p_granted IS NULL THEN
    RAISE EXCEPTION 'Invalid consent parameters' USING ERRCODE = '22023';
  END IF;

  INSERT INTO app_data.user_consents (user_id, consent_key, policy_version, granted, recorded_at)
  VALUES (principal, p_consent_key, clean_version, p_granted, pg_catalog.clock_timestamp())
  ON CONFLICT (user_id, consent_key) DO UPDATE
  SET policy_version = EXCLUDED.policy_version,
      granted = EXCLUDED.granted,
      recorded_at = EXCLUDED.recorded_at
  RETURNING * INTO row_out;

  RETURN pg_catalog.jsonb_build_object(
    'consent_key', row_out.consent_key,
    'policy_version', row_out.policy_version,
    'granted', row_out.granted,
    'recorded_at', row_out.recorded_at
  );
END;
$$;

CREATE FUNCTION tally_api.group_create_v1(
  p_name text,
  p_tz text DEFAULT 'Europe/Istanbul',
  p_week_start smallint DEFAULT 1
)
RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER SET search_path = ''
AS $$
DECLARE
  principal uuid := app_private.sync_principal();
  clean_name text := btrim(coalesce(p_name, ''));
  new_group app_data.groups%ROWTYPE;
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM app_data.profiles WHERE id = principal AND deleted_at IS NULL
  ) THEN
    RAISE EXCEPTION 'Active profile required' USING ERRCODE = '42501';
  END IF;

  IF char_length(clean_name) NOT BETWEEN 1 AND 100
     OR p_tz IS NULL OR NOT app_private.is_timezone_name(p_tz)
     OR p_week_start IS NULL OR p_week_start NOT BETWEEN 1 AND 7 THEN
    RAISE EXCEPTION 'Invalid group parameters' USING ERRCODE = '22023';
  END IF;

  new_group.id := pg_catalog.gen_random_uuid();
  INSERT INTO app_data.groups (id, owner_user_id, name, tz, week_start)
  VALUES (new_group.id, principal, clean_name, p_tz, p_week_start)
  RETURNING * INTO new_group;

  INSERT INTO app_data.memberships (group_id, user_id, role, status)
  VALUES (new_group.id, principal, 'owner', 'active');

  SELECT * INTO new_group FROM app_data.groups WHERE id = new_group.id;

  RETURN pg_catalog.jsonb_build_object(
    'id', new_group.id,
    'name', new_group.name,
    'tz', new_group.tz,
    'week_start', new_group.week_start,
    'access_epoch', new_group.access_epoch,
    'role', 'owner'
  );
END;
$$;

CREATE FUNCTION tally_api.group_invite_create_v1(
  p_group_id uuid,
  p_token_hash bytea,
  p_max_uses smallint DEFAULT 10,
  p_ttl_hours integer DEFAULT 72
)
RETURNS uuid
LANGUAGE plpgsql SECURITY DEFINER SET search_path = ''
AS $$
DECLARE
  principal uuid := app_private.sync_principal();
  invite_id uuid;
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

  IF p_token_hash IS NULL OR octet_length(p_token_hash) <> 32
     OR p_max_uses IS NULL OR p_max_uses NOT BETWEEN 1 AND 50
     OR p_ttl_hours IS NULL OR p_ttl_hours NOT BETWEEN 1 AND 168 THEN
    RAISE EXCEPTION 'Invalid invite parameters' USING ERRCODE = '22023';
  END IF;

  INSERT INTO app_private.invites (group_id, token_hash, max_uses, expires_at)
  VALUES (
    p_group_id,
    p_token_hash,
    p_max_uses,
    pg_catalog.clock_timestamp() + make_interval(hours => p_ttl_hours)
  )
  RETURNING id INTO invite_id;

  RETURN invite_id;
END;
$$;

CREATE FUNCTION tally_api.group_invite_preview_v1(p_token_hash bytea)
RETURNS jsonb
LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = ''
AS $$
DECLARE
  principal uuid := app_private.sync_principal();
  preview_row record;
  active_members bigint;
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM app_data.profiles WHERE id = principal AND deleted_at IS NULL
  ) THEN
    RAISE EXCEPTION 'Active profile required' USING ERRCODE = '42501';
  END IF;

  IF p_token_hash IS NULL OR octet_length(p_token_hash) <> 32 THEN
    RAISE EXCEPTION 'Invite unavailable' USING ERRCODE = '22023';
  END IF;

  SELECT i.group_id, i.expires_at, i.uses, i.max_uses, g.name, g.tz
  INTO preview_row
  FROM app_private.invites i
  JOIN app_data.groups g ON g.id = i.group_id
  WHERE i.token_hash = p_token_hash
    AND i.revoked_at IS NULL
    AND i.expires_at > pg_catalog.clock_timestamp()
    AND i.uses < i.max_uses;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Invite unavailable' USING ERRCODE = '22023';
  END IF;

  SELECT count(*) INTO active_members
  FROM app_data.memberships m
  WHERE m.group_id = preview_row.group_id AND m.status = 'active';

  RETURN pg_catalog.jsonb_build_object(
    'group_id', preview_row.group_id,
    'name', preview_row.name,
    'tz', preview_row.tz,
    'active_member_count', active_members,
    'expires_at', preview_row.expires_at
  );
END;
$$;

CREATE FUNCTION tally_api.group_join_by_token_hash_v1(p_token_hash bytea)
RETURNS uuid
LANGUAGE plpgsql SECURITY DEFINER SET search_path = ''
AS $$
BEGIN
  IF p_token_hash IS NULL OR octet_length(p_token_hash) <> 32 THEN
    RAISE EXCEPTION 'Invite unavailable' USING ERRCODE = '22023';
  END IF;
  RETURN app_private.redeem_group_invite(p_token_hash);
END;
$$;

CREATE FUNCTION tally_api.group_leave_v1(p_group_id uuid)
RETURNS void
LANGUAGE plpgsql SECURITY DEFINER SET search_path = ''
AS $$
DECLARE
  principal uuid := app_private.sync_principal();
  caller_role app_data.group_role;
  other_active_count bigint;
BEGIN
  SELECT m.role INTO caller_role
  FROM app_data.memberships m
  WHERE m.group_id = p_group_id AND m.user_id = principal AND m.status = 'active'
  FOR UPDATE;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Active membership required' USING ERRCODE = '42501';
  END IF;

  IF caller_role = 'owner' THEN
    SELECT count(*) INTO other_active_count
    FROM app_data.memberships m
    WHERE m.group_id = p_group_id AND m.user_id <> principal AND m.status = 'active';

    IF other_active_count > 0 THEN
      RAISE EXCEPTION 'Transfer group ownership before leaving' USING ERRCODE = '42501';
    END IF;

    DELETE FROM app_data.groups WHERE id = p_group_id;
    RETURN;
  END IF;

  UPDATE app_data.memberships
  SET status = 'left'
  WHERE group_id = p_group_id AND user_id = principal AND status = 'active';
END;
$$;

CREATE FUNCTION tally_api.group_list_v1()
RETURNS jsonb
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = ''
AS $$
  SELECT coalesce(
    jsonb_agg(
      jsonb_build_object(
        'id', g.id,
        'name', g.name,
        'tz', g.tz,
        'week_start', g.week_start,
        'access_epoch', g.access_epoch,
        'role', m.role::text,
        'leaderboard_opt_out', m.leaderboard_opt_out,
        'member_count', (
          SELECT count(*) FROM app_data.memberships m2
          WHERE m2.group_id = g.id AND m2.status = 'active'
        )
      ) ORDER BY g.created_at DESC, g.id
    ),
    '[]'::jsonb
  )
  FROM app_data.memberships m
  JOIN app_data.groups g ON g.id = m.group_id
  JOIN app_data.profiles p ON p.id = m.user_id
  WHERE m.user_id = app_private.sync_principal() AND m.status = 'active' AND p.deleted_at IS NULL;
$$;

CREATE FUNCTION tally_api.group_feed_v1(
  p_group_id uuid,
  p_limit integer DEFAULT 50
)
RETURNS jsonb
LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = ''
AS $$
DECLARE
  principal uuid := app_private.sync_principal();
  bounded_limit integer := least(greatest(coalesce(p_limit, 50), 1), 100);
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM app_data.memberships m
    JOIN app_data.profiles p ON p.id = m.user_id
    WHERE m.group_id = p_group_id AND m.user_id = principal AND m.status = 'active' AND p.deleted_at IS NULL
  ) THEN
    RAISE EXCEPTION 'Active membership required' USING ERRCODE = '42501';
  END IF;

  RETURN coalesce((
    SELECT jsonb_agg(item ORDER BY created_at DESC)
    FROM (
      SELECT jsonb_build_object(
        'id', ev.id,
        'group_id', ev.group_id,
        'actor_id', ev.actor_id,
        'actor_name', actor_p.display_name,
        'event_type', ev.event_type,
        'payload', ev.payload_projection,
        'created_at', ev.created_at
      ) AS item,
      ev.created_at
      FROM app_data.feed_events ev
      JOIN app_data.profiles actor_p ON actor_p.id = ev.actor_id AND actor_p.deleted_at IS NULL
      WHERE ev.group_id = p_group_id
        AND ev.revoked_at IS NULL
        AND NOT EXISTS (
          SELECT 1 FROM app_data.blocks b
          WHERE (b.blocker_id = principal AND b.blocked_id = ev.actor_id)
             OR (b.blocker_id = ev.actor_id AND b.blocked_id = principal)
        )
      ORDER BY ev.created_at DESC, ev.id
      LIMIT bounded_limit
    ) sub
  ), '[]'::jsonb);
END;
$$;

CREATE FUNCTION tally_api.group_leaderboard_v1(
  p_group_id uuid,
  p_tracker_id uuid,
  p_since date DEFAULT NULL,
  p_until date DEFAULT NULL
)
RETURNS jsonb
LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = ''
AS $$
DECLARE
  principal uuid := app_private.sync_principal();
  group_tz text;
  tracker_privacy text;
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM app_data.memberships m
    JOIN app_data.profiles p ON p.id = m.user_id
    WHERE m.group_id = p_group_id
      AND m.user_id = principal
      AND m.status = 'active'
      AND p.deleted_at IS NULL
  ) THEN
    RAISE EXCEPTION 'Active membership required' USING ERRCODE = '42501';
  END IF;

  SELECT g.tz INTO group_tz FROM app_data.groups g WHERE g.id = p_group_id;
  SELECT t.privacy_class INTO tracker_privacy
  FROM app_data.trackers t
  WHERE t.id = p_tracker_id AND t.group_id = p_group_id AND t.scope = 'group';

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Group tracker not found' USING ERRCODE = '22023';
  END IF;

  IF tracker_privacy = 'sensitive' THEN
    RETURN '[]'::jsonb;
  END IF;

  RETURN coalesce((
    WITH eligible_obs AS (
      SELECT s.user_id AS author_id, v.value_num
      FROM app_data.entry_shares s
      JOIN app_data.memberships viewer
        ON viewer.group_id = s.group_id AND viewer.user_id = principal AND viewer.status = 'active'
      JOIN app_data.profiles viewer_profile
        ON viewer_profile.id = viewer.user_id AND viewer_profile.deleted_at IS NULL
      JOIN app_data.memberships am
        ON am.group_id = s.group_id AND am.user_id = s.user_id
       AND am.status = 'active' AND am.join_epoch = s.join_epoch
      JOIN app_data.participations part
        ON part.tracker_id = p_tracker_id AND part.group_id = p_group_id
       AND part.user_id = s.user_id AND part.active AND part.leaderboard_opt_in
      JOIN app_data.entries e ON e.user_id = s.user_id AND e.id = s.entry_id
      JOIN app_data.share_metric_bindings b ON b.share_id = s.id
      JOIN app_private.eligible_metric_mappings m ON m.id = b.mapping_id
      JOIN app_data.entry_values v ON v.user_id = b.user_id AND v.entry_id = b.entry_id
        AND v.metric_id = b.source_metric_id AND v.metric_revision = m.source_revision
      WHERE s.target_tracker_id = p_tracker_id
        AND s.revoked_at IS NULL
        AND e.deleted_at IS NULL
        AND e.source IN ('manual', 'timer')
        AND v.value_num IS NOT NULL
        AND NOT am.leaderboard_opt_out
        AND NOT EXISTS (
          SELECT 1 FROM app_data.blocks block
          WHERE (block.blocker_id = principal AND block.blocked_id = s.user_id)
             OR (block.blocker_id = s.user_id AND block.blocked_id = principal)
        )
        AND (p_since IS NULL OR (e.occurred_at AT TIME ZONE group_tz)::date >= p_since)
        AND (p_until IS NULL OR (e.occurred_at AT TIME ZONE group_tz)::date < p_until)
    ),
    totals AS (
      SELECT e.author_id, p.display_name, sum(e.value_num) AS score
      FROM eligible_obs e
      JOIN app_data.profiles p ON p.id = e.author_id AND p.deleted_at IS NULL
      GROUP BY e.author_id, p.display_name
    ),
    ranked AS (
      SELECT
        dense_rank() OVER (ORDER BY t.score DESC)::integer AS rank,
        t.author_id,
        t.display_name,
        t.score
      FROM totals t
    )
    SELECT jsonb_agg(
      jsonb_build_object(
        'rank', r.rank,
        'user_id', r.author_id,
        'display_name', r.display_name,
        'total', r.score::text
      ) ORDER BY r.rank ASC, r.author_id ASC
    )
    FROM ranked r
  ), '[]'::jsonb);
END;
$$;

CREATE FUNCTION tally_api.group_nudge_v1(
  p_group_id uuid,
  p_target_user_id uuid
)
RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER SET search_path = ''
AS $$
DECLARE
  principal uuid := app_private.sync_principal();
  today_utc date := (pg_catalog.clock_timestamp() AT TIME ZONE 'UTC')::date;
  allows_nudges boolean;
  nudge_id uuid;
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

  IF p_target_user_id IS NULL OR p_target_user_id = principal THEN
    RAISE EXCEPTION 'Invalid nudge target' USING ERRCODE = '22023';
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM app_data.memberships tm
    JOIN app_data.profiles tp ON tp.id = tm.user_id
    WHERE tm.group_id = p_group_id
      AND tm.user_id = p_target_user_id
      AND tm.status = 'active'
      AND tp.deleted_at IS NULL
  ) THEN
    RAISE EXCEPTION 'Target is not an active member' USING ERRCODE = '22023';
  END IF;

  IF EXISTS (
    SELECT 1 FROM app_data.blocks b
    WHERE (b.blocker_id = principal AND b.blocked_id = p_target_user_id)
       OR (b.blocker_id = p_target_user_id AND b.blocked_id = principal)
  ) THEN
    RAISE EXCEPTION 'Nudge unavailable due to block state' USING ERRCODE = '42501';
  END IF;

  SELECT coalesce(np.gentle_nudges, true) INTO allows_nudges
  FROM app_data.notification_preferences np
  WHERE np.user_id = p_target_user_id;

  IF coalesce(allows_nudges, true) = false THEN
    RAISE EXCEPTION 'Recipient disabled gentle nudges' USING ERRCODE = '42501';
  END IF;

  BEGIN
    INSERT INTO app_data.group_nudges (group_id, sender_id, target_user_id, nudge_day_utc)
    VALUES (p_group_id, principal, p_target_user_id, today_utc)
    RETURNING id INTO nudge_id;
  EXCEPTION WHEN unique_violation THEN
    RAISE EXCEPTION 'Daily nudge limit reached' USING ERRCODE = 'PT429';
  END;

  RETURN pg_catalog.jsonb_build_object(
    'id', nudge_id,
    'group_id', p_group_id,
    'target_user_id', p_target_user_id,
    'nudge_day_utc', today_utc
  );
END;
$$;

REVOKE ALL ON FUNCTION
  tally_api.consent_record_v1(text, text, boolean),
  tally_api.group_create_v1(text, text, smallint),
  tally_api.group_invite_create_v1(uuid, bytea, smallint, integer),
  tally_api.group_invite_preview_v1(bytea),
  tally_api.group_join_by_token_hash_v1(bytea),
  tally_api.group_leave_v1(uuid),
  tally_api.group_list_v1(),
  tally_api.group_feed_v1(uuid, integer),
  tally_api.group_leaderboard_v1(uuid, uuid, date, date),
  tally_api.group_nudge_v1(uuid, uuid)
FROM PUBLIC, anon, authenticated, service_role;

GRANT EXECUTE ON FUNCTION
  tally_api.consent_record_v1(text, text, boolean),
  tally_api.group_create_v1(text, text, smallint),
  tally_api.group_invite_create_v1(uuid, bytea, smallint, integer),
  tally_api.group_invite_preview_v1(bytea),
  tally_api.group_join_by_token_hash_v1(bytea),
  tally_api.group_leave_v1(uuid),
  tally_api.group_list_v1(),
  tally_api.group_feed_v1(uuid, integer),
  tally_api.group_leaderboard_v1(uuid, uuid, date, date),
  tally_api.group_nudge_v1(uuid, uuid)
TO authenticated;

RESET ROLE;
REVOKE CREATE ON SCHEMA tally_api FROM tally_data_owner;
NOTIFY pgrst, 'reload schema';
COMMIT;
