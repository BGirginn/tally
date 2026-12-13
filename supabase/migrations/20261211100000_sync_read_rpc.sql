BEGIN;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'tally_sync_reader') THEN
    CREATE ROLE tally_sync_reader NOLOGIN NOINHERIT NOBYPASSRLS;
  ELSIF EXISTS (
    SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'tally_sync_reader'
      AND (rolcanlogin OR rolinherit OR rolbypassrls OR rolsuper
        OR rolcreatedb OR rolcreaterole OR rolreplication)
  ) THEN
    RAISE EXCEPTION 'Unexpected privileges on role tally_sync_reader';
  END IF;
END;
$$;
GRANT tally_sync_reader TO CURRENT_USER;
ALTER DEFAULT PRIVILEGES FOR ROLE tally_sync_reader REVOKE EXECUTE ON FUNCTIONS FROM PUBLIC;
GRANT USAGE, CREATE ON SCHEMA tally_api TO tally_sync_reader;
GRANT USAGE ON SCHEMA app_data, app_private, extensions TO tally_sync_reader;
GRANT EXECUTE ON FUNCTION extensions.hmac(bytea, bytea, text) TO tally_sync_reader;

-- PostgREST stores verified JWT claims in request.jwt.claims. Older
-- Supabase auth.uid() definitions also use the legacy per-claim setting.
-- Bind the fallback at creation without granting private auth schema usage.
CREATE FUNCTION app_private.sync_principal()
RETURNS uuid LANGUAGE sql STABLE SET search_path = ''
RETURN coalesce(
  (nullif(current_setting('request.jwt.claims', true), '')::jsonb->>'sub')::uuid,
  auth.uid()
);
ALTER FUNCTION app_private.sync_principal() OWNER TO tally_data_owner;
REVOKE ALL ON FUNCTION app_private.sync_principal() FROM PUBLIC, anon, authenticated, service_role;
GRANT EXECUTE ON FUNCTION app_private.sync_principal() TO tally_sync_reader;

SET LOCAL ROLE tally_data_owner;
CREATE OR REPLACE FUNCTION app_private.lock_sync_account()
RETURNS uuid
LANGUAGE plpgsql SET search_path = ''
AS $$
DECLARE
  principal uuid := app_private.sync_principal();
BEGIN
  PERFORM 1 FROM app_data.profiles p WHERE p.id = principal AND p.deleted_at IS NULL FOR SHARE;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Active account required' USING ERRCODE = '42501';
  END IF;

  INSERT INTO app_private.sync_heads (user_id) VALUES (principal) ON CONFLICT DO NOTHING;
  PERFORM 1 FROM app_private.sync_heads h WHERE h.user_id = principal FOR UPDATE;
  RETURN principal;
END;
$$;

CREATE OR REPLACE FUNCTION app_private.require_sync_device(device_id uuid)
RETURNS uuid
LANGUAGE plpgsql STABLE SET search_path = ''
AS $$
DECLARE
  principal uuid := app_private.sync_principal();
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM app_private.devices d JOIN app_data.profiles p ON p.id = d.user_id
    WHERE (d.user_id, d.id) = (principal, device_id) AND d.revoked_at IS NULL AND p.deleted_at IS NULL
  ) THEN
    RAISE EXCEPTION 'Active device required' USING ERRCODE = '42501';
  END IF;
  RETURN principal;
END;
$$;

CREATE TABLE app_private.sync_deployment (
  singleton boolean PRIMARY KEY DEFAULT true CHECK (singleton),
  channel text NOT NULL CHECK (channel IN ('dev', 'staging', 'prod'))
);
ALTER TABLE app_private.sync_deployment ENABLE ROW LEVEL SECURITY;
ALTER TABLE app_private.sync_deployment FORCE ROW LEVEL SECURITY;
RESET ROLE;

GRANT SELECT (id, deleted_at), UPDATE (display_name) ON app_data.profiles TO tally_sync_reader;
CREATE POLICY sync_active_profile ON app_data.profiles FOR SELECT TO tally_sync_reader
  USING (id = (SELECT app_private.sync_principal()) AND deleted_at IS NULL);
-- PostgreSQL row locking requires UPDATE privileges. The reader has no
-- profile write routine and receives only the column privilege for the lock.
CREATE POLICY sync_lock_active_profile ON app_data.profiles FOR UPDATE TO tally_sync_reader
  USING (id = (SELECT app_private.sync_principal()) AND deleted_at IS NULL)
  WITH CHECK (id = (SELECT app_private.sync_principal()) AND deleted_at IS NULL);

GRANT SELECT ON app_data.trackers, app_data.metrics, app_data.metric_revisions, app_data.metric_units,
  app_data.entries, app_data.entry_values, app_data.timer_segments, app_data.goals, app_data.goal_revisions,
  app_data.groups, app_data.memberships, app_data.participations, app_data.entry_shares,
  app_data.share_metric_bindings, app_data.metric_mappings TO tally_sync_reader;
GRANT SELECT ON app_private.eligible_metric_mappings TO tally_sync_reader;

CREATE POLICY sync_member ON app_data.memberships FOR SELECT TO tally_sync_reader
  USING (user_id = (SELECT app_private.sync_principal()) AND status = 'active');
CREATE POLICY sync_group ON app_data.groups FOR SELECT TO tally_sync_reader
  USING (EXISTS (SELECT 1 FROM app_data.memberships m WHERE m.group_id = groups.id));
CREATE POLICY sync_tracker ON app_data.trackers FOR SELECT TO tally_sync_reader
  USING (owner_user_id = (SELECT app_private.sync_principal()) OR EXISTS (
    SELECT 1 FROM app_data.memberships m WHERE m.group_id = trackers.group_id));
CREATE POLICY sync_metric ON app_data.metrics FOR SELECT TO tally_sync_reader
  USING (EXISTS (SELECT 1 FROM app_data.trackers t WHERE t.id = metrics.tracker_id));
CREATE POLICY sync_metric_revision ON app_data.metric_revisions FOR SELECT TO tally_sync_reader
  USING (EXISTS (SELECT 1 FROM app_data.trackers t WHERE t.id = metric_revisions.tracker_id));
CREATE POLICY sync_unit ON app_data.metric_units FOR SELECT TO tally_sync_reader USING (true);
CREATE POLICY sync_entry ON app_data.entries FOR SELECT TO tally_sync_reader
  USING (user_id = (SELECT app_private.sync_principal()));
CREATE POLICY sync_entry_value ON app_data.entry_values FOR SELECT TO tally_sync_reader
  USING (user_id = (SELECT app_private.sync_principal()));
CREATE POLICY sync_timer ON app_data.timer_segments FOR SELECT TO tally_sync_reader
  USING (user_id = (SELECT app_private.sync_principal()));
CREATE POLICY sync_goal ON app_data.goals FOR SELECT TO tally_sync_reader
  USING (scope = 'user' AND EXISTS (SELECT 1 FROM app_data.trackers t WHERE t.id = goals.tracker_id));
CREATE POLICY sync_goal_revision ON app_data.goal_revisions FOR SELECT TO tally_sync_reader
  USING (EXISTS (SELECT 1 FROM app_data.goals g WHERE g.id = goal_revisions.goal_id));
CREATE POLICY sync_participation ON app_data.participations FOR SELECT TO tally_sync_reader
  USING (user_id = (SELECT app_private.sync_principal()) AND active);
CREATE POLICY sync_share ON app_data.entry_shares FOR SELECT TO tally_sync_reader
  USING (user_id = (SELECT app_private.sync_principal()));
CREATE POLICY sync_binding ON app_data.share_metric_bindings FOR SELECT TO tally_sync_reader
  USING (user_id = (SELECT app_private.sync_principal()));
CREATE POLICY sync_mapping ON app_data.metric_mappings FOR SELECT TO tally_sync_reader
  USING (EXISTS (SELECT 1 FROM app_data.trackers t WHERE t.id = metric_mappings.source_tracker_id
           AND t.owner_user_id = (SELECT app_private.sync_principal()))
    AND EXISTS (SELECT 1 FROM app_data.trackers t WHERE t.id = metric_mappings.target_tracker_id));

GRANT SELECT, INSERT, UPDATE (high_seq) ON app_private.sync_heads TO tally_sync_reader;
GRANT SELECT, INSERT, UPDATE (revoked_at) ON app_private.devices TO tally_sync_reader;
GRANT SELECT ON app_private.sync_changes TO tally_sync_reader;
GRANT SELECT, INSERT, DELETE, UPDATE (item_count) ON app_private.snapshot_sessions TO tally_sync_reader;
GRANT SELECT, INSERT ON app_private.snapshot_items TO tally_sync_reader;
GRANT SELECT ON app_private.sync_cursor_keys, app_private.sync_deployment, app_private.app_config TO tally_sync_reader;

CREATE POLICY sync_own_head ON app_private.sync_heads TO tally_sync_reader
  USING (user_id = (SELECT app_private.sync_principal())) WITH CHECK (user_id = (SELECT app_private.sync_principal()));
CREATE POLICY sync_own_devices ON app_private.devices TO tally_sync_reader
  USING (user_id = (SELECT app_private.sync_principal())) WITH CHECK (user_id = (SELECT app_private.sync_principal()));
CREATE POLICY sync_own_changes ON app_private.sync_changes FOR SELECT TO tally_sync_reader
  USING (user_id = (SELECT app_private.sync_principal()));
CREATE POLICY sync_own_stage ON app_private.snapshot_sessions TO tally_sync_reader
  USING (user_id = (SELECT app_private.sync_principal())) WITH CHECK (user_id = (SELECT app_private.sync_principal()));
CREATE POLICY sync_own_stage_item ON app_private.snapshot_items TO tally_sync_reader
  USING (EXISTS (SELECT 1 FROM app_private.snapshot_sessions s WHERE s.id = snapshot_items.snapshot_id))
  WITH CHECK (EXISTS (SELECT 1 FROM app_private.snapshot_sessions s WHERE s.id = snapshot_items.snapshot_id));
CREATE POLICY sync_verify_key ON app_private.sync_cursor_keys FOR SELECT TO tally_sync_reader USING (true);
CREATE POLICY sync_deployment_config ON app_private.sync_deployment FOR SELECT TO tally_sync_reader USING (true);
CREATE POLICY sync_rollout_config ON app_private.app_config FOR SELECT TO tally_sync_reader USING (true);

GRANT EXECUTE ON FUNCTION
  app_private.lock_sync_account(),
  app_private.register_sync_device(uuid),
  app_private.require_sync_device(uuid),
  app_private.revoke_sync_device(uuid),
  app_private.start_sync_snapshot(uuid),
  app_private.read_sync_snapshot(uuid, uuid, bigint, integer),
  app_private.sync_entry_projection(uuid, uuid),
  app_private.sync_tracker_projection(uuid, uuid),
  app_private.sync_goal_projection(uuid, uuid),
  app_private.sync_share_projection(uuid, uuid),
  app_private.sync_personal_projection(uuid, app_private.sync_entity_kind, uuid),
  app_private.sync_cursor_mac(text, uuid, uuid, bytea),
  app_private.sign_sync_cursor(uuid, text, bigint, uuid, timestamptz),
  app_private.verify_sync_cursor(uuid, text, text, uuid),
  app_private.read_sync_projection_page(uuid, bigint, integer),
  app_private.read_sync_change_page(uuid, bigint, integer),
  app_private.read_sync_snapshot_page(uuid, uuid, text, integer),
  app_private.pull_sync_page(uuid, text, integer)
TO tally_sync_reader;

SET LOCAL ROLE tally_sync_reader;

CREATE FUNCTION tally_api.sync_read_limit_v1()
RETURNS integer
LANGUAGE plpgsql STABLE SET search_path = ''
AS $$
DECLARE
  page_limit integer;
BEGIN
  SELECT min(cfg.max_pull_size) INTO page_limit
  FROM app_private.sync_deployment d
  JOIN app_private.app_config cfg ON cfg.channel = d.channel
  HAVING count(*) = 2 AND bool_and(cfg.sync_enabled);
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Synchronization is unavailable' USING ERRCODE = 'PT503';
  END IF;
  PERFORM set_config('response.headers', '[{"Cache-Control":"private, no-store"}]', true);
  RETURN page_limit;
END;
$$;

CREATE FUNCTION tally_api.sync_register_device_v1(device_id uuid)
RETURNS void
LANGUAGE plpgsql SECURITY DEFINER SET search_path = ''
AS $$
BEGIN
  PERFORM tally_api.sync_read_limit_v1();
  PERFORM app_private.register_sync_device(device_id);
END;
$$;

CREATE FUNCTION tally_api.sync_revoke_device_v1(device_id uuid)
RETURNS void
LANGUAGE sql SECURITY DEFINER SET search_path = ''
AS $$
  SELECT app_private.revoke_sync_device(device_id);
$$;

CREATE FUNCTION tally_api.sync_begin_snapshot_v1(device_id uuid)
RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER SET search_path = ''
AS $$
BEGIN
  PERFORM tally_api.sync_read_limit_v1();
  RETURN app_private.start_sync_snapshot(device_id);
END;
$$;

CREATE FUNCTION tally_api.sync_snapshot_page_v1(
  device_id uuid, snapshot_id uuid, page_token text DEFAULT NULL, page_size integer DEFAULT 100
)
RETURNS jsonb
LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = ''
AS $$
DECLARE
  page_limit integer := tally_api.sync_read_limit_v1();
BEGIN
  IF page_size IS NULL OR page_size NOT BETWEEN 1 AND 200 THEN
    RAISE EXCEPTION 'Invalid snapshot page size' USING ERRCODE = '22023';
  END IF;
  RETURN app_private.read_sync_snapshot_page(device_id, snapshot_id, page_token, least(page_size, page_limit));
END;
$$;

CREATE FUNCTION tally_api.sync_pull_v1(device_id uuid, cursor_value text, page_size integer DEFAULT 100)
RETURNS jsonb
LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = ''
AS $$
DECLARE
  page_limit integer := tally_api.sync_read_limit_v1();
BEGIN
  IF page_size IS NULL OR page_size NOT BETWEEN 1 AND 200 THEN
    RAISE EXCEPTION 'Invalid synchronization page size' USING ERRCODE = '22023';
  END IF;
  RETURN app_private.pull_sync_page(device_id, cursor_value, least(page_size, page_limit));
END;
$$;

GRANT EXECUTE ON FUNCTION tally_api.sync_register_device_v1(uuid), tally_api.sync_revoke_device_v1(uuid),
  tally_api.sync_begin_snapshot_v1(uuid), tally_api.sync_snapshot_page_v1(uuid, uuid, text, integer),
  tally_api.sync_pull_v1(uuid, text, integer) TO authenticated;

RESET ROLE;
REVOKE CREATE ON SCHEMA tally_api FROM tally_sync_reader;
NOTIFY pgrst, 'reload schema';
COMMIT;
