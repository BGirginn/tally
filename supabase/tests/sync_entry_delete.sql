BEGIN;
CREATE EXTENSION IF NOT EXISTS pgtap WITH SCHEMA extensions;
SET LOCAL search_path = extensions, pg_catalog;
SELECT plan(17);

CREATE FUNCTION pg_temp.uid(n integer) RETURNS uuid LANGUAGE sql IMMUTABLE AS $$
  SELECT ('00000000-0000-4000-8000-' || lpad((850 + n)::text, 12, '0'))::uuid;
$$;

INSERT INTO auth.users (id) SELECT pg_temp.uid(n) FROM generate_series(1, 2) n;
INSERT INTO app_data.profiles (id, display_name, tz, locale)
SELECT pg_temp.uid(n), 'Sync delete fixture', 'UTC', 'en' FROM generate_series(1, 2) n;
INSERT INTO app_data.trackers (id, scope, owner_user_id, name)
SELECT pg_temp.uid(10 + n), 'user', pg_temp.uid(n), 'Personal' FROM generate_series(1, 2) n;
INSERT INTO app_data.metrics (id, tracker_id, key, kind, dimension_key)
SELECT pg_temp.uid(20 + n), pg_temp.uid(10 + n), 'pages', 'number', 'pages' FROM generate_series(1, 2) n;
INSERT INTO app_data.metric_revisions (tracker_id, metric_id, revision, kind, label)
SELECT tracker_id, id, 1, kind, key FROM app_data.metrics;
INSERT INTO app_data.entries (user_id, id, tracker_id, revision, occurred_at, tz, utc_offset_minutes, local_date)
SELECT pg_temp.uid(n), pg_temp.uid(30 + n), pg_temp.uid(10 + n), 2, '2026-12-09 12:00Z', 'UTC', 0, '2026-12-09'
FROM generate_series(1, 2) n;
INSERT INTO app_data.entry_values (user_id, entry_id, tracker_id, metric_id, metric_revision, kind, value_num)
SELECT pg_temp.uid(n), pg_temp.uid(30 + n), pg_temp.uid(10 + n), pg_temp.uid(20 + n), 1, 'number', 10
FROM generate_series(1, 2) n;
SET CONSTRAINTS ALL IMMEDIATE;

SELECT set_config('request.jwt.claim.sub', pg_temp.uid(1)::text, true);
SELECT set_config('request.jwt.claims', jsonb_build_object('sub', pg_temp.uid(1), 'role', 'authenticated')::text, true);
SELECT app_private.register_sync_device(pg_temp.uid(3));
SELECT app_private.register_sync_device(pg_temp.uid(4));

SET CONSTRAINTS ALL DEFERRED;
INSERT INTO app_data.groups (id, owner_user_id, name, tz)
VALUES (pg_temp.uid(50), pg_temp.uid(2), 'Shared delete fixture', 'UTC');
INSERT INTO app_data.memberships (group_id, user_id, role)
VALUES (pg_temp.uid(50), pg_temp.uid(2), 'owner'), (pg_temp.uid(50), pg_temp.uid(1), 'member');
INSERT INTO app_data.trackers (id, scope, group_id, name)
VALUES (pg_temp.uid(51), 'group', pg_temp.uid(50), 'Group tracker');
INSERT INTO app_data.metrics (id, tracker_id, key, kind, dimension_key)
VALUES (pg_temp.uid(52), pg_temp.uid(51), 'pages', 'number', 'pages');
INSERT INTO app_data.metric_revisions (tracker_id, metric_id, revision, kind, label)
VALUES (pg_temp.uid(51), pg_temp.uid(52), 1, 'number', 'Pages');
INSERT INTO app_data.participations (tracker_id, group_id, user_id)
VALUES (pg_temp.uid(51), pg_temp.uid(50), pg_temp.uid(1));
SELECT set_config('request.jwt.claim.sub', pg_temp.uid(2)::text, true);
SELECT set_config('request.jwt.claims', jsonb_build_object('sub', pg_temp.uid(2), 'role', 'authenticated')::text, true);
CREATE TEMP TABLE approved_mapping AS
SELECT app_private.approve_metric_mapping(pg_temp.uid(21), 1, pg_temp.uid(52), 1) AS id;
SELECT set_config('request.jwt.claim.sub', pg_temp.uid(1)::text, true);
SELECT set_config('request.jwt.claims', jsonb_build_object('sub', pg_temp.uid(1), 'role', 'authenticated')::text, true);
SELECT app_private.create_entry_share(pg_temp.uid(31), pg_temp.uid(51),
  (SELECT access_epoch FROM app_data.memberships WHERE group_id = pg_temp.uid(50) AND user_id = pg_temp.uid(1)),
  ARRAY(SELECT id FROM approved_mapping));
SET CONSTRAINTS ALL IMMEDIATE;
CREATE TEMP TABLE pre_delete_epoch AS SELECT access_epoch FROM app_data.groups WHERE id = pg_temp.uid(50);


CREATE FUNCTION pg_temp.delete_entry(op integer, entry integer, base bigint, dependencies uuid[] DEFAULT ARRAY[]::uuid[])
RETURNS jsonb LANGUAGE sql AS $$
  SELECT app_private.delete_entry_sync(pg_temp.uid(3), pg_temp.uid(op), pg_temp.uid(entry), base, dependencies);
$$;

SELECT is(pg_temp.delete_entry(40, 31, 1, ARRAY[pg_temp.uid(45)])->>'status', 'deferred',
  'unsatisfied dependency does not delete a record');
SELECT is((SELECT count(*) FROM app_private.sync_receipts), 0::bigint, 'deferral leaves no durable receipt');
SELECT is(pg_temp.delete_entry(41, 32, 2)->>'code', 'not_found',
  'entry owned by another account is indistinguishable from an absent entry');
SELECT is(pg_temp.delete_entry(42, 31, 7)->>'current_revision', '2',
  'an unissued future base cannot delete an entry');
SELECT is(pg_temp.delete_entry(43, 31, 1)->>'revision', '3',
  'a valid stale delete wins against an edit');
SELECT ok((SELECT deleted_at IS NOT NULL FROM app_data.entries WHERE id = pg_temp.uid(31)),
  'delete is persisted as a tombstone');
SELECT ok((SELECT revoked_at IS NOT NULL FROM app_data.entry_shares WHERE entry_id = pg_temp.uid(31)),
  'tombstone revokes the shared projection in the same transaction');
SELECT ok((SELECT g.access_epoch > p.access_epoch FROM app_data.groups g CROSS JOIN pre_delete_epoch p
  WHERE g.id = pg_temp.uid(50)), 'tombstone advances the group access epoch');
SELECT is(app_private.delete_entry_sync(pg_temp.uid(4), pg_temp.uid(43), pg_temp.uid(31), 1, ARRAY[]::uuid[])->>'revision',
  '3', 'the second device receives the original ACK');
SELECT is(pg_temp.delete_entry(43, 31, 2)->>'code', 'idempotency_mismatch',
  'a changed base with an existing mutation ID is rejected');
SELECT is(pg_temp.delete_entry(44, 31, 2)->>'revision', '3',
  'another valid delete returns the existing tombstone revision');
SELECT is((SELECT count(*) FROM app_private.sync_changes), 1::bigint, 'two deletes create only one change');
SELECT is(app_private.read_sync_change_page(pg_temp.uid(4), 0, 1)->'changes'->0->>'revision',
  '3', 'the second device can pull the tombstone');
SELECT is_empty(
  $$SELECT 1 FROM app_private.personal_daily_rollup(pg_temp.uid(11), DATE '2026-12-09', DATE '2026-12-10')$$,
  'the deleted entry disappears from daily stats in the same transaction');
SELECT throws_ok(
  $$UPDATE app_data.entries SET deleted_at = NULL WHERE id = pg_temp.uid(31)$$,
  '55000', NULL, 'a stale write cannot clear the tombstone');
SELECT throws_ok($test$DO $body$ BEGIN
  UPDATE app_private.sync_rate_limits SET used = 120, minute_started = date_trunc('minute', statement_timestamp(), 'UTC')
  WHERE user_id = pg_temp.uid(1);
  PERFORM pg_temp.delete_entry(45, 31, 1);
END $body$$test$, 'PT429', NULL, 'new mutation exceeding the account rate is rejected');

SELECT lives_ok($test$DO $body$ BEGIN
  UPDATE app_private.sync_rate_limits SET used = 120, minute_started = date_trunc('minute', statement_timestamp(), 'UTC')
  WHERE user_id = pg_temp.uid(1);
  PERFORM pg_temp.delete_entry(43, 31, 1);
END $body$$test$, 'replaying an existing receipt is free even at the rate ceiling');

SELECT * FROM finish();
ROLLBACK;
