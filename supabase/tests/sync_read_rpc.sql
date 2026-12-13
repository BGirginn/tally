BEGIN;
CREATE EXTENSION IF NOT EXISTS pgtap WITH SCHEMA extensions;
SET LOCAL search_path = extensions, pg_catalog;
SELECT plan(16);

CREATE FUNCTION pg_temp.uid(n integer) RETURNS uuid LANGUAGE sql IMMUTABLE AS $$
  SELECT ('00000000-0000-4000-8000-' || lpad((1300 + n)::text, 12, '0'))::uuid;
$$;
CREATE FUNCTION pg_temp.sign_in(n integer) RETURNS void LANGUAGE plpgsql AS $$
BEGIN
  PERFORM set_config('request.jwt.claim.sub', '', true);
  PERFORM set_config('request.jwt.claims', jsonb_build_object('sub', pg_temp.uid(n), 'role', 'authenticated')::text, true);
END;
$$;
INSERT INTO auth.users (id) SELECT pg_temp.uid(n) FROM generate_series(1, 2) n;
INSERT INTO app_data.profiles (id, display_name, tz, locale)
SELECT pg_temp.uid(n), 'Read RPC fixture', 'UTC', 'en' FROM generate_series(1, 2) n;
INSERT INTO app_data.trackers (id, scope, owner_user_id, name)
VALUES (pg_temp.uid(10), 'user', pg_temp.uid(1), 'Personal'),
       (pg_temp.uid(11), 'user', pg_temp.uid(2), 'Other');
INSERT INTO app_data.metrics (id, tracker_id, key, kind, dimension_key)
VALUES (pg_temp.uid(20), pg_temp.uid(10), 'pages', 'number', 'pages'),
       (pg_temp.uid(21), pg_temp.uid(11), 'pages', 'number', 'pages');
INSERT INTO app_data.metric_revisions (tracker_id, metric_id, revision, kind, label)
SELECT tracker_id, id, 1, kind, key FROM app_data.metrics;
GRANT USAGE ON SCHEMA extensions TO authenticated, anon;
SELECT pg_temp.sign_in(1);

SELECT ok(NOT has_function_privilege('anon', 'tally_api.sync_begin_snapshot_v1(uuid)', 'EXECUTE'),
  'anonymous role cannot invoke snapshot creation');
SELECT ok(NOT has_function_privilege('service_role', 'tally_api.sync_pull_v1(uuid,text,integer)', 'EXECUTE'),
  'service role does not acquire a separate sync RPC grant');
SELECT ok(NOT pg_has_role('authenticated', 'tally_sync_reader', 'MEMBER')
  AND NOT (SELECT rolbypassrls OR rolcanlogin FROM pg_roles WHERE rolname = 'tally_sync_reader'),
  'definer role cannot log in or bypass tenant policies');
SELECT ok(NOT has_schema_privilege('authenticated', 'app_private', 'USAGE')
  AND NOT has_table_privilege('authenticated', 'app_private.sync_cursor_keys', 'SELECT'),
  'mobile callers cannot read signing material or call internal functions');

SET LOCAL ROLE authenticated;
SELECT throws_ok($$SELECT tally_api.sync_register_device_v1(pg_temp.uid(3))$$,
  'PT503', NULL, 'sync RPC starts disabled with no deployment selected');
RESET ROLE;
INSERT INTO app_private.sync_deployment (channel) VALUES ('dev');
UPDATE app_private.app_config SET sync_enabled = true WHERE channel = 'dev' AND platform = 'ios';
SET LOCAL ROLE authenticated;
SELECT throws_ok($$SELECT tally_api.sync_register_device_v1(pg_temp.uid(3))$$,
  'PT503', NULL, 'an enabled flag on one platform cannot bypass the shared rollout gate');
RESET ROLE;
UPDATE app_private.app_config SET sync_enabled = true WHERE channel = 'dev';

SET LOCAL ROLE authenticated;
SELECT lives_ok($$SELECT tally_api.sync_register_device_v1(pg_temp.uid(3))$$,
  'authenticated account can register a device without direct data grants');
RESET ROLE;
SELECT set_config('request.jwt.claim.sub', pg_temp.uid(1)::text, true);
SELECT app_private.upsert_entry_sync(pg_temp.uid(3), pg_temp.uid(40), 0, '{}', jsonb_build_object(
  'id', pg_temp.uid(30), 'tracker_id', pg_temp.uid(10), 'occurred_at', '2026-12-09T12:00:00Z',
  'timezone', 'UTC', 'utc_offset_minutes', 0, 'local_date', '2026-12-09', 'capture_mode', 'manual',
  'values', jsonb_build_array(jsonb_build_object('type', 'number', 'metric_id', pg_temp.uid(20), 'value', '11'))
));
SELECT set_config('request.jwt.claim.sub', '', true);
SET LOCAL ROLE authenticated;
CREATE TEMP TABLE rpc_snapshot AS
SELECT (tally_api.sync_begin_snapshot_v1(pg_temp.uid(3))->>'snapshot_id')::uuid AS id;
CREATE TEMP TABLE rpc_final_page AS
SELECT tally_api.sync_snapshot_page_v1(pg_temp.uid(3), id) AS page FROM rpc_snapshot;
SELECT results_eq(
  $$SELECT item->'record'->>'id' FROM rpc_final_page, jsonb_array_elements(page->'items') item ORDER BY 1$$,
  $$VALUES (pg_temp.uid(10)::text), (pg_temp.uid(30)::text)$$,
  'definer snapshot includes only the caller tracker and entry');
SELECT is(current_setting('response.headers', true), '[{"Cache-Control":"private, no-store"}]',
  'PostgREST gets a private no-store response policy');
SELECT is((SELECT jsonb_array_length(tally_api.sync_pull_v1(pg_temp.uid(3), page->>'tail_cursor')->'changes')
  FROM rpc_final_page), 0, 'signed recovery cursor works under authenticated RPC');
SELECT pg_temp.sign_in(2);
SELECT tally_api.sync_register_device_v1(pg_temp.uid(3));
SELECT throws_ok(
  $$SELECT tally_api.sync_snapshot_page_v1(pg_temp.uid(3), id) FROM rpc_snapshot$$,
  'PT404', NULL, 'another account cannot read the same staging ID even with the same device UUID');
SELECT throws_ok(
  $$SELECT tally_api.sync_pull_v1(pg_temp.uid(3), page->>'tail_cursor') FROM rpc_final_page$$,
  '22023', NULL, 'another account cannot reuse a signed cursor from this RPC');
SELECT pg_temp.sign_in(1);
RESET ROLE;
UPDATE app_private.app_config SET sync_enabled = false WHERE channel = 'dev';
SET LOCAL ROLE authenticated;
SELECT throws_ok(
  $$SELECT tally_api.sync_pull_v1(pg_temp.uid(3), page->>'tail_cursor') FROM rpc_final_page$$,
  'PT503', NULL, 'direct RPC respects the server kill switch');
SELECT lives_ok($$SELECT tally_api.sync_revoke_device_v1(pg_temp.uid(3))$$,
  'owner can revoke a device when the sync gate is off');
RESET ROLE;
SELECT ok((SELECT revoked_at IS NOT NULL FROM app_private.devices WHERE (user_id, id) = (pg_temp.uid(1), pg_temp.uid(3)))
  AND NOT EXISTS (SELECT 1 FROM app_private.snapshot_sessions WHERE user_id = pg_temp.uid(1)),
  'revocation applies only to its account and clears the stage');
SET LOCAL ROLE anon;
SELECT throws_ok($$SELECT tally_api.sync_register_device_v1(pg_temp.uid(3))$$,
  '42501', NULL, 'anonymous invocation fails in PostgreSQL');
RESET ROLE;
SELECT * FROM finish();
ROLLBACK;
