BEGIN;
CREATE EXTENSION IF NOT EXISTS pgtap WITH SCHEMA extensions;
SET LOCAL search_path = extensions, pg_catalog;
SELECT plan(24);

CREATE FUNCTION pg_temp.uid(n integer) RETURNS uuid LANGUAGE sql IMMUTABLE AS $$
  SELECT ('00000000-0000-4000-8000-' || lpad((1100 + n)::text, 12, '0'))::uuid;
$$;
CREATE FUNCTION pg_temp.sign_in(n integer) RETURNS void LANGUAGE plpgsql AS $$
BEGIN
  PERFORM set_config('request.jwt.claim.sub', pg_temp.uid(n)::text, true);
  PERFORM set_config('request.jwt.claims', jsonb_build_object('sub', pg_temp.uid(n), 'role', 'authenticated')::text, true);
END;
$$;
INSERT INTO auth.users (id) SELECT pg_temp.uid(n) FROM generate_series(1, 2) n;
INSERT INTO app_data.profiles (id, display_name, tz, locale)
SELECT pg_temp.uid(n), 'Snapshot fixture', 'UTC', 'en' FROM generate_series(1, 2) n;
INSERT INTO app_data.trackers (id, scope, owner_user_id, name)
VALUES (pg_temp.uid(10), 'user', pg_temp.uid(1), 'Personal'),
  (pg_temp.uid(11), 'user', pg_temp.uid(2), 'Another account');
INSERT INTO app_data.metrics (id, tracker_id, key, kind, dimension_key)
VALUES (pg_temp.uid(20), pg_temp.uid(10), 'pages', 'number', 'pages'),
  (pg_temp.uid(21), pg_temp.uid(11), 'pages', 'number', 'pages');
INSERT INTO app_data.metric_revisions (tracker_id, metric_id, revision, kind, label, required, precision)
SELECT tracker_id, id, 1, kind, key, true, 2 FROM app_data.metrics;

CREATE FUNCTION pg_temp.record_entry(n integer, amount text)
RETURNS jsonb LANGUAGE sql AS $$
  SELECT jsonb_build_object('id', pg_temp.uid(n), 'tracker_id', pg_temp.uid(10),
    'occurred_at', '2026-12-09T12:00:00Z', 'timezone', 'UTC', 'utc_offset_minutes', 0,
    'local_date', '2026-12-09', 'capture_mode', 'manual',
    'values', jsonb_build_array(jsonb_build_object('type', 'number', 'metric_id', pg_temp.uid(20), 'value', amount)));
$$;
SELECT pg_temp.sign_in(1);
SELECT app_private.register_sync_device(pg_temp.uid(3));
SELECT app_private.register_sync_device(pg_temp.uid(4));
SELECT app_private.upsert_entry_sync(pg_temp.uid(3), pg_temp.uid(40), 0, '{}', pg_temp.record_entry(30, '1.10'));
SELECT app_private.upsert_entry_sync(pg_temp.uid(3), pg_temp.uid(41), 0, '{}', pg_temp.record_entry(31, '2.20'));

CREATE TEMP TABLE started_snapshot AS
SELECT (app_private.start_sync_snapshot(pg_temp.uid(4))->>'snapshot_id')::uuid AS id;
CREATE FUNCTION pg_temp.read_snapshot(after_item bigint, page_size integer)
RETURNS jsonb LANGUAGE sql AS $$
  SELECT app_private.read_sync_snapshot(pg_temp.uid(4), id, after_item, page_size) FROM started_snapshot;
$$;

SELECT is((app_private.start_sync_snapshot(pg_temp.uid(4))->>'snapshot_id')::uuid,
  (SELECT id FROM started_snapshot), 'restarting a still valid session returns the same snapshot');
SELECT is(pg_temp.read_snapshot(0, 1)->'items'->0->>'entity_type', 'tracker',
  'tracker definitions precede the entries during restore');
SELECT is(pg_temp.read_snapshot(0, 1)->>'has_more', 'true', 'first page indicates more items');
SELECT is(pg_temp.read_snapshot(0, 1)->>'next_item', '1', 'cursor advances to the last scanned row');

SELECT app_private.upsert_entry_sync(pg_temp.uid(3), pg_temp.uid(42), 1, '{}', pg_temp.record_entry(30, '10.10'));
SELECT app_private.delete_entry_sync(pg_temp.uid(3), pg_temp.uid(43), pg_temp.uid(31), 1, '{}');
SELECT is(
  pg_temp.read_snapshot(1, 1)->'items'->0->'record'->'values'->0->>'value', '1.10',
  'edit after the watermark cannot modify immutable staging data');
SELECT is(
  pg_temp.read_snapshot(2, 1)->'items'->0->'record'->>'id', pg_temp.uid(31)::text,
  'an entry deleted during paging was in the starting snapshot');
SELECT is(pg_temp.read_snapshot(2, 1)->>'tail_seq', '2', 'final page contains the original watermark');
SELECT results_eq(
  $$SELECT c->>'kind', c->>'seq' FROM jsonb_array_elements(
    app_private.read_sync_projection_page(pg_temp.uid(4), 2, 200)->'changes') c$$,
  $$VALUES ('upsert'::text, '3'::text), ('delete'::text, '4'::text)$$,
  'snapshot tail delivers exactly the later edit and delete in sequence');
SELECT is(app_private.read_sync_projection_page(pg_temp.uid(4), 2, 200)
  ->'changes'->0->'value'->'record'->'values'->0->>'value','10.10', 'tail projects the accepted decimal');
SELECT is(jsonb_array_length(app_private.read_sync_projection_page(pg_temp.uid(4), 0, 2)->'changes'),
  0, 'obsolete upserts cannot reveal a newer or deleted record through an old event');
SELECT is(app_private.read_sync_projection_page(pg_temp.uid(4), 0, 2)->>'next_seq','2',
  'a filtered page advances by the scanned events');

SELECT throws_ok(
  $$SELECT app_private.read_sync_snapshot(pg_temp.uid(3), id, 0, 2) FROM started_snapshot$$,
  'PT404', NULL, 'snapshot IDs are bound even to one device within the account');
SELECT pg_temp.sign_in(2);
SELECT app_private.register_sync_device(pg_temp.uid(5));
SELECT throws_ok(
  $$SELECT app_private.read_sync_snapshot(pg_temp.uid(5), id, 0, 2) FROM started_snapshot$$,
  'PT404', NULL, 'another account cannot read private staging data');
SELECT pg_temp.sign_in(1);
UPDATE app_private.snapshot_sessions SET expires_at = statement_timestamp() - interval '1 second';
SELECT throws_ok($$SELECT pg_temp.read_snapshot(0, 2)$$, 'PT410', NULL, 'expired sessions must be replaced');
SELECT ok((app_private.start_sync_snapshot(pg_temp.uid(4))->>'snapshot_id')::uuid <> (SELECT id FROM started_snapshot),
  'replacement session has a fresh ID and watermark');
SELECT ok(NOT has_table_privilege('authenticated', 'app_private.snapshot_items', 'SELECT')
  AND NOT has_function_privilege('authenticated', 'app_private.read_sync_projection_page(uuid,bigint,integer)', 'EXECUTE'),
  'clients cannot bypass cursor validation through raw staging or internal readers');
-- End the replacement session before staging a private share intent.
UPDATE app_private.snapshot_sessions SET expires_at = statement_timestamp() - interval '1 second';
SELECT is(app_private.purge_expired_sync_snapshots(1), 1::bigint, 'expiry cleanup removes one session');
SELECT is((SELECT count(*) FROM app_private.snapshot_items), 0::bigint, 'expiry cleanup also removes staged data');
INSERT INTO app_data.groups (id, owner_user_id, name, tz) VALUES (pg_temp.uid(60), pg_temp.uid(2), 'Snapshot share', 'UTC');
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
SELECT pg_temp.sign_in(2);
CREATE TEMP TABLE approved_snapshot_mapping AS
SELECT app_private.approve_metric_mapping(pg_temp.uid(20), 1, pg_temp.uid(62), 1) AS id;
SELECT pg_temp.sign_in(1);
CREATE TEMP TABLE snapshot_share AS
SELECT app_private.create_entry_share(pg_temp.uid(30), pg_temp.uid(61),
  (SELECT access_epoch FROM app_data.memberships WHERE user_id = pg_temp.uid(1)),
  ARRAY(SELECT id FROM approved_snapshot_mapping)) AS id;
UPDATE started_snapshot SET id = (app_private.start_sync_snapshot(pg_temp.uid(4))->>'snapshot_id')::uuid;
SELECT is(pg_temp.read_snapshot(2, 1)->'items'->0->>'entity_type', 'share',
  'snapshot includes the owner share intent but no group tracker');
UPDATE app_data.groups SET name = 'Renamed' WHERE id = pg_temp.uid(60);
SELECT is(pg_temp.read_snapshot(2, 1)->'items'->0->>'entity_type', 'share',
  'an unrelated group change preserves the eligible frozen share intent');
SELECT app_private.revoke_entry_share(id) FROM snapshot_share;
SELECT is(jsonb_array_length(pg_temp.read_snapshot(2, 1)->'items'), 0,
  'a revoked share is removed even from an already staged page');
SELECT is(pg_temp.read_snapshot(2, 1)->>'tail_seq', '4',
  'a filtered final page still returns the original tail position');
SELECT app_private.revoke_sync_device(pg_temp.uid(4));
SELECT throws_ok($$SELECT pg_temp.read_snapshot(0, 1)$$, '42501', NULL,
  'revoked device cannot use a captured snapshot ID');
SELECT is((SELECT count(*) FROM app_private.snapshot_items), 0::bigint,
  'revoking a device purges its staged data in the same transaction');
SELECT * FROM finish();
ROLLBACK;
