BEGIN;
CREATE EXTENSION IF NOT EXISTS pgtap WITH SCHEMA extensions;
SET LOCAL search_path = extensions, pg_catalog;
SELECT plan(19);

CREATE FUNCTION pg_temp.uid(n integer) RETURNS uuid LANGUAGE sql IMMUTABLE AS $$
  SELECT ('00000000-0000-4000-8000-' || lpad((1500 + n)::text, 12, '0'))::uuid;
$$;
CREATE FUNCTION pg_temp.sign_in(n integer) RETURNS void LANGUAGE plpgsql AS $$
BEGIN
  PERFORM set_config('request.jwt.claims', jsonb_build_object('sub', pg_temp.uid(n), 'role', 'authenticated')::text, true);
END;
$$;
INSERT INTO auth.users (id) SELECT pg_temp.uid(n) FROM generate_series(1, 2) n;
INSERT INTO app_data.profiles (id, display_name, tz, locale)
SELECT pg_temp.uid(n), 'Write RPC fixture', 'UTC', 'en' FROM generate_series(1, 2) n;
INSERT INTO app_data.trackers (id, scope, owner_user_id, name)
VALUES (pg_temp.uid(10), 'user', pg_temp.uid(1), 'Personal'), (pg_temp.uid(11), 'user', pg_temp.uid(2), 'Foreign');
INSERT INTO app_data.metrics (id, tracker_id, key, kind, dimension_key)
VALUES (pg_temp.uid(20), pg_temp.uid(10), 'pages', 'number', 'pages'),
       (pg_temp.uid(21), pg_temp.uid(11), 'pages', 'number', 'pages');
INSERT INTO app_data.metric_revisions (tracker_id, metric_id, revision, kind, label, precision, required)
SELECT tracker_id, id, 1, kind, key, 2, true FROM app_data.metrics;
INSERT INTO app_private.sync_deployment (channel) VALUES ('dev');
UPDATE app_private.app_config SET sync_enabled = true WHERE channel = 'dev';
GRANT USAGE ON SCHEMA extensions TO authenticated, anon;

CREATE FUNCTION pg_temp.mutation(op integer, entry integer, base text, amount text,
  deps uuid[] DEFAULT '{}', tracker integer DEFAULT 10)
RETURNS jsonb LANGUAGE sql AS $$
  SELECT jsonb_build_object('mutation_id', pg_temp.uid(op), 'base_revision', base, 'depends_on', deps,
    'entity_type', 'entry', 'operation', 'upsert', 'record', jsonb_build_object(
      'id', pg_temp.uid(entry), 'tracker_id', pg_temp.uid(tracker),
      'occurred_at', '2026-12-09T12:00:00Z', 'timezone', 'UTC', 'utc_offset_minutes', 0,
      'local_date', '2026-12-09', 'capture_mode', 'manual',
      'values', jsonb_build_array(jsonb_build_object('type', 'number', 'metric_id', pg_temp.uid(20), 'value', amount))));
$$;
CREATE FUNCTION pg_temp.delete_mutation(op integer, entry integer, base text)
RETURNS jsonb LANGUAGE sql AS $$
  SELECT jsonb_build_object('mutation_id', pg_temp.uid(op), 'base_revision', base, 'depends_on', '[]'::jsonb,
    'entity_type', 'entry', 'operation', 'delete', 'record', jsonb_build_object('id', pg_temp.uid(entry)));
$$;

SELECT pg_temp.sign_in(1);
SET LOCAL ROLE authenticated;
SELECT tally_api.sync_register_device_v1(pg_temp.uid(3));
SELECT tally_api.sync_register_device_v1(pg_temp.uid(4));
CREATE TEMP TABLE initial_write AS SELECT jsonb_build_array(
  pg_temp.mutation(40, 30, '0', '1.23'),
  pg_temp.mutation(41, 31, '0', '1.234'),
  pg_temp.mutation(42, 32, '0', '3.33'),
  pg_temp.mutation(43, 30, '1', '4.44', ARRAY[pg_temp.uid(40)]),
  pg_temp.mutation(44, 33, '0', '5.55', ARRAY[pg_temp.uid(41)])
) AS request;
CREATE TEMP TABLE first_ack AS
SELECT tally_api.sync_push_entries_v1(pg_temp.uid(3), request) AS response FROM initial_write;
SELECT results_eq(
  $$SELECT item->>'status', item->>'revision', item->>'code'
    FROM first_ack, jsonb_array_elements(response->'results') item$$,
  $$VALUES ('applied'::text, '1'::text, NULL::text), ('rejected', NULL, 'validation_failed'),
     ('applied', '1', NULL), ('applied', '2', NULL), ('deferred', NULL, 'dependency_pending')$$,
  'ordered batch commits valid entries, an inner correction and a terminal item error');
SELECT ok((SELECT response ? 'server_time' FROM first_ack), 'push carries server time');
SELECT is((SELECT tally_api.sync_push_entries_v1(pg_temp.uid(4), request)->'results' FROM initial_write),
  (SELECT response->'results' FROM first_ack), 'another device can retry the batch without extra writes');
SELECT is(tally_api.sync_push_entries_v1(pg_temp.uid(4), jsonb_build_array(
  pg_temp.mutation(40, 30, '0', '2')))->'results'->0->>'code',
  'idempotency_mismatch', 'different batch cannot reuse a committed intent');
SELECT is(tally_api.sync_push_entries_v1(pg_temp.uid(4), jsonb_build_array(
  pg_temp.mutation(45, 30, '1', '9')))->'results'->0->>'current_revision',
  '2', 'stale edit from a second device fails compare-and-set');
SELECT is(tally_api.sync_push_entries_v1(pg_temp.uid(4), jsonb_build_array(
  pg_temp.delete_mutation(46, 30, '1')))->'results'->0->>'revision',
  '3', 'stale delete wins in the RPC');
SELECT is(tally_api.sync_push_entries_v1(pg_temp.uid(3), jsonb_build_array(
  pg_temp.mutation(47, 30, '2', '9')))->'results'->0->>'current_revision',
  '3', 'an upsert cannot resurrect the deleted entry');
SELECT is(tally_api.sync_push_entries_v1(pg_temp.uid(3), jsonb_build_array(
  pg_temp.mutation(48, 35, '0', '9', '{}', 11)))->'results'->0->>'code',
  'not_found', 'the write role cannot create an entry on another account tracker');
SELECT throws_ok($$SELECT tally_api.sync_push_entries_v1(pg_temp.uid(3),
  jsonb_build_array(pg_temp.mutation(49, 36, '0', '1'), '{"record":{}}'::jsonb))$$,
  'PT422', NULL, 'structurally invalid batch is rejected before any write');
SELECT throws_ok($$SELECT tally_api.sync_push_entries_v1(pg_temp.uid(99), request) FROM initial_write$$,
  '42501', NULL, 'unknown device cannot submit a batch');
RESET ROLE;
SELECT is((SELECT count(*) FROM app_private.sync_changes), 4::bigint, 'failed and replayed mutations did not allocate changes');
SELECT is_empty($$SELECT 1 FROM app_data.entries WHERE id IN (pg_temp.uid(31), pg_temp.uid(35), pg_temp.uid(36))$$,
  'rejected records leave no partial data');
SELECT is_empty($$SELECT 1 FROM app_private.sync_receipts WHERE mutation_id = pg_temp.uid(44)$$,
  'deferred dependency leaves no durable terminal receipt');
SELECT ok(NOT has_function_privilege('anon', 'tally_api.sync_push_entries_v1(uuid,jsonb)', 'EXECUTE')
  AND NOT has_table_privilege('authenticated', 'app_data.entries', 'INSERT'),
  'grant allows only authenticated RPC execution, not direct writes');
SELECT ok(NOT has_table_privilege('tally_sync_writer', 'app_private.sync_cursor_keys', 'SELECT'),
  'entry writer cannot read the signing key');
INSERT INTO app_data.groups (id, owner_user_id, name, tz)
VALUES (pg_temp.uid(60), pg_temp.uid(2), 'Batch share fixture', 'UTC');
INSERT INTO app_data.memberships (group_id, user_id, role)
VALUES (pg_temp.uid(60), pg_temp.uid(2), 'owner'), (pg_temp.uid(60), pg_temp.uid(1), 'member');
INSERT INTO app_data.trackers (id, scope, group_id, name)
VALUES (pg_temp.uid(61), 'group', pg_temp.uid(60), 'Group tracker');
INSERT INTO app_data.metrics (id, tracker_id, key, kind, dimension_key)
VALUES (pg_temp.uid(62), pg_temp.uid(61), 'pages', 'number', 'pages');
INSERT INTO app_data.metric_revisions (tracker_id, metric_id, revision, kind, label, precision)
VALUES (pg_temp.uid(61), pg_temp.uid(62), 1, 'number', 'Pages', 2);
INSERT INTO app_data.participations (tracker_id, group_id, user_id)
VALUES (pg_temp.uid(61), pg_temp.uid(60), pg_temp.uid(1));
SET CONSTRAINTS ALL IMMEDIATE;
SET CONSTRAINTS ALL DEFERRED;
SELECT set_config('request.jwt.claim.sub', pg_temp.uid(2)::text, true);
CREATE TEMP TABLE approved_batch_mapping AS
SELECT app_private.approve_metric_mapping(pg_temp.uid(20), 1, pg_temp.uid(62), 1) AS id;
SELECT set_config('request.jwt.claim.sub', pg_temp.uid(1)::text, true);
SELECT app_private.create_entry_share(pg_temp.uid(32), pg_temp.uid(61),
  (SELECT access_epoch FROM app_data.memberships WHERE user_id = pg_temp.uid(1)),
  ARRAY(SELECT id FROM approved_batch_mapping));
SELECT set_config('request.jwt.claim.sub', '', true);
CREATE TEMP TABLE batch_pre_delete AS SELECT access_epoch FROM app_data.groups WHERE id = pg_temp.uid(60);
SET LOCAL ROLE authenticated;
SELECT is(tally_api.sync_push_entries_v1(pg_temp.uid(3), jsonb_build_array(
  pg_temp.delete_mutation(50, 32, '1')))->'results'->0->>'revision', '2',
  'registered caller can delete an entry that currently has a group share');
RESET ROLE;
SELECT ok((SELECT revoked_at IS NOT NULL FROM app_data.entry_shares WHERE entry_id = pg_temp.uid(32)),
  'the writer revokes the original share via the entry tombstone');
SELECT ok((SELECT g.access_epoch > b.access_epoch FROM app_data.groups g CROSS JOIN batch_pre_delete b
  WHERE g.id = pg_temp.uid(60)), 'group access epoch advances within the batch transaction');
UPDATE app_private.app_config SET sync_enabled = false WHERE channel = 'dev';
SET LOCAL ROLE authenticated;
SELECT throws_ok($$SELECT tally_api.sync_push_entries_v1(pg_temp.uid(3), request) FROM initial_write$$,
  'PT503', NULL, 'write RPC cannot bypass configured rollout');
RESET ROLE;

SELECT * FROM finish();
ROLLBACK;
