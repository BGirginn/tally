BEGIN;
CREATE EXTENSION IF NOT EXISTS pgtap WITH SCHEMA extensions;
SET LOCAL search_path = extensions, pg_catalog;
SELECT plan(26);

CREATE FUNCTION pg_temp.uid(n integer) RETURNS uuid LANGUAGE sql IMMUTABLE AS $$
  SELECT ('00000000-0000-4000-8000-' || lpad((1000 + n)::text, 12, '0'))::uuid;
$$;
INSERT INTO auth.users (id) SELECT pg_temp.uid(n) FROM generate_series(1, 2) n;
INSERT INTO app_data.profiles (id, display_name, tz, locale)
SELECT pg_temp.uid(n), 'Upsert fixture', 'UTC', 'en' FROM generate_series(1, 2) n;
INSERT INTO app_data.trackers (id, scope, owner_user_id, name)
VALUES (pg_temp.uid(10), 'user', pg_temp.uid(1), 'Reading'),
  (pg_temp.uid(11), 'user', pg_temp.uid(2), 'Foreign'),
  (pg_temp.uid(12), 'user', pg_temp.uid(1), 'Timer');
INSERT INTO app_data.metrics (id, tracker_id, key, kind, dimension_key)
VALUES (pg_temp.uid(20), pg_temp.uid(10), 'pages', 'number', 'pages'),
  (pg_temp.uid(21), pg_temp.uid(10), 'finished', 'boolean', 'boolean'),
  (pg_temp.uid(22), pg_temp.uid(12), 'seconds', 'duration', 'duration');
INSERT INTO app_data.metric_revisions (tracker_id, metric_id, revision, kind, label, required, precision)
SELECT tracker_id, id, 1, kind, key, kind <> 'boolean',
  CASE WHEN kind = 'duration' THEN 3 WHEN kind = 'number' THEN 2 ELSE 0 END
FROM app_data.metrics;

SELECT set_config('request.jwt.claim.sub', pg_temp.uid(1)::text, true);
SELECT set_config('request.jwt.claims', jsonb_build_object('sub', pg_temp.uid(1), 'role', 'authenticated')::text, true);
SELECT app_private.register_sync_device(pg_temp.uid(3));
SELECT app_private.register_sync_device(pg_temp.uid(4));

CREATE FUNCTION pg_temp.manual_record(amount text, entry integer DEFAULT 31, tracker integer DEFAULT 10)
RETURNS jsonb LANGUAGE sql AS $$
  SELECT jsonb_build_object('id', pg_temp.uid(entry), 'tracker_id', pg_temp.uid(tracker),
    'occurred_at', '2026-11-01T05:30:00Z', 'timezone', 'America/New_York', 'utc_offset_minutes', -240,
    'local_date', '2026-11-01', 'capture_mode', 'manual', 'time_origin', 'legacy_assumed',
    'values', jsonb_build_array(
      jsonb_build_object('type', 'number', 'metric_id', pg_temp.uid(20), 'value', amount),
      jsonb_build_object('type', 'boolean', 'metric_id', pg_temp.uid(21), 'value', false)));
$$;
CREATE FUNCTION pg_temp.timer_record(amount text, entry integer)
RETURNS jsonb LANGUAGE sql AS $$
  SELECT jsonb_build_object('id', pg_temp.uid(entry), 'tracker_id', pg_temp.uid(12),
    'occurred_at', '2026-11-01T06:31:00Z', 'timezone', 'America/New_York', 'utc_offset_minutes', -300,
    'local_date', '2026-11-01', 'capture_mode', 'timer', 'values',
    jsonb_build_array(jsonb_build_object('type', 'duration', 'metric_id', pg_temp.uid(22), 'value', amount)),
    'segments', jsonb_build_array(jsonb_build_object('started_at', '2026-11-01T05:30:00Z',
      'ended_at', '2026-11-01T06:30:00Z', 'elapsed_ms', 3600000)));
$$;
CREATE FUNCTION pg_temp.upsert(op integer, base bigint, record jsonb, device integer DEFAULT 3)
RETURNS jsonb LANGUAGE sql AS $$
  SELECT app_private.upsert_entry_sync(pg_temp.uid(device), pg_temp.uid(op), base, ARRAY[]::uuid[], record);
$$;

SELECT is(pg_temp.upsert(40, 0, pg_temp.manual_record('-90071992547409.91'))->>'revision', '1',
  'record is created from an exact signed decimal and a boolean');
SELECT is((SELECT value_num FROM app_data.entry_values WHERE entry_id = pg_temp.uid(31) AND metric_id = pg_temp.uid(20)),
  -90071992547409.91::numeric, 'decimal survives the complete wire-to-database path');
SELECT is((SELECT time_origin FROM app_data.entries WHERE id = pg_temp.uid(31)), 'legacy_assumed'::text,
  'an imported local-time assumption survives as provenance');
SELECT is(pg_temp.upsert(40, 0, pg_temp.manual_record('-90071992547409.91'), 4)->>'revision', '1',
  'another active device receives the original creation ACK');
SELECT is(pg_temp.upsert(40, 0, pg_temp.manual_record('1'), 4)->>'code', 'idempotency_mismatch',
  'same intention identifier with a changed amount is rejected');
SELECT is(pg_temp.upsert(41, 1, pg_temp.manual_record('4.25'))->>'revision', '2', 'first edit wins');
SELECT is(pg_temp.upsert(42, 1, pg_temp.manual_record('5'), 4)->>'current_revision', '2',
  'stale edit cannot overwrite the winning device');
SELECT is(pg_temp.upsert(43, 2, pg_temp.manual_record('6.123'))->>'code', 'validation_failed',
  'invalid precision becomes a terminal result');
SELECT is(pg_temp.upsert(44, 2, jsonb_set(pg_temp.manual_record('2'), '{values}',
  (pg_temp.manual_record('2')->'values') - 0))->>'code', 'validation_failed',
  'missing required value is rejected within the mutation');
SELECT results_eq(
  $$SELECT e.revision, v.value_num FROM app_data.entries e JOIN app_data.entry_values v ON v.entry_id = e.id
    WHERE e.id = pg_temp.uid(31) AND v.metric_id = pg_temp.uid(20)$$,
  $$VALUES (2::bigint, 4.25::numeric)$$, 'failed edits leave revision and winning value unchanged');
SELECT is(pg_temp.upsert(45, 0, pg_temp.manual_record('1', 32, 11))->>'code', 'not_found',
  'other accounts' || chr(39) || ' trackers cannot be written');
SELECT is(pg_temp.upsert(46, 0, pg_temp.manual_record('1', 32) || '{"utc_offset_minutes": -300}')->>'code',
  'validation_failed', 'IANA offset validates the correct side of a repeated local hour');
SELECT is(pg_temp.upsert(47, 0, pg_temp.manual_record('1', 32) || '{"trust": 4}')->>'code',
  'validation_failed', 'client cannot send a trust override');
SELECT is(pg_temp.upsert(48, 0, pg_temp.timer_record('3600', 33))->>'revision', '1', 'create timer with raw segments');
SELECT is((SELECT trust FROM app_data.entries WHERE id = pg_temp.uid(33)), 2::smallint,
  'consistent timer is classified by the server');
SELECT is(pg_temp.upsert(49, 1, pg_temp.timer_record('3500', 33))->>'revision', '2', 'duration correction saves');
SELECT is((SELECT trust FROM app_data.entries WHERE id = pg_temp.uid(33)), 1::smallint,
  'duration correction can lower timer trust');
SELECT app_private.delete_entry_sync(pg_temp.uid(4), pg_temp.uid(50), pg_temp.uid(31), 1, ARRAY[]::uuid[]);
SELECT is(pg_temp.upsert(51, 2, pg_temp.manual_record('7'))->>'current_revision', '3',
  'an offline edit cannot resurrect the tombstone');
SELECT is((SELECT count(*) FROM app_private.sync_changes), 5::bigint,
  'only the create, two timer writes, accepted edit and tombstone enter the stream');

-- Share the optional numeric metric from a newer definition.
UPDATE app_data.trackers SET version = 2 WHERE id = pg_temp.uid(10);
INSERT INTO app_data.metrics (id, tracker_id, key, kind, dimension_key)
VALUES (pg_temp.uid(23), pg_temp.uid(10), 'optional_pages', 'number', 'pages');
INSERT INTO app_data.metric_revisions (tracker_id, metric_id, revision, tracker_version, kind, label, precision)
VALUES (pg_temp.uid(10), pg_temp.uid(23), 1, 2, 'number', 'Optional pages', 2);
CREATE FUNCTION pg_temp.with_optional(amount text, optional_amount text) RETURNS jsonb LANGUAGE sql AS $$
  SELECT jsonb_set(pg_temp.manual_record(amount, 34), '{values}',
    (pg_temp.manual_record(amount, 34)->'values') || jsonb_build_array(
      jsonb_build_object('type', 'number', 'metric_id', pg_temp.uid(23), 'value', optional_amount)));
$$;
SELECT is(pg_temp.upsert(52, 0, pg_temp.with_optional('9', '2'))->>'revision', '1',
  'new entry sees newly published optional metric');
INSERT INTO app_data.groups (id, owner_user_id, name, tz)
VALUES (pg_temp.uid(60), pg_temp.uid(2), 'Upsert shares', 'UTC');
INSERT INTO app_data.memberships (group_id, user_id, role)
VALUES (pg_temp.uid(60), pg_temp.uid(2), 'owner'), (pg_temp.uid(60), pg_temp.uid(1), 'member');
INSERT INTO app_data.trackers (id, scope, group_id, name)
VALUES (pg_temp.uid(61), 'group', pg_temp.uid(60), 'Group tracker');
INSERT INTO app_data.metrics (id, tracker_id, key, kind, dimension_key)
VALUES (pg_temp.uid(62), pg_temp.uid(61), 'pages', 'number', 'pages');
INSERT INTO app_data.metric_revisions (tracker_id, metric_id, revision, kind, label)
VALUES (pg_temp.uid(61), pg_temp.uid(62), 1, 'number', 'Pages');
INSERT INTO app_data.participations (tracker_id, group_id, user_id)
VALUES (pg_temp.uid(61), pg_temp.uid(60), pg_temp.uid(1));
SET CONSTRAINTS ALL IMMEDIATE;
SET CONSTRAINTS ALL DEFERRED;
SELECT set_config('request.jwt.claim.sub', pg_temp.uid(2)::text, true);
SELECT set_config('request.jwt.claims', jsonb_build_object('sub', pg_temp.uid(2), 'role', 'authenticated')::text, true);
CREATE TEMP TABLE approved_edit_mapping AS
SELECT app_private.approve_metric_mapping(pg_temp.uid(23), 1, pg_temp.uid(62), 1) AS id;
SELECT set_config('request.jwt.claim.sub', pg_temp.uid(1)::text, true);
SELECT set_config('request.jwt.claims', jsonb_build_object('sub', pg_temp.uid(1), 'role', 'authenticated')::text, true);
SELECT app_private.create_entry_share(pg_temp.uid(34), pg_temp.uid(61),
  (SELECT access_epoch FROM app_data.memberships WHERE user_id = pg_temp.uid(1)),
  ARRAY(SELECT id FROM approved_edit_mapping));
CREATE TEMP TABLE pre_edit_epoch AS SELECT access_epoch FROM app_data.groups WHERE id = pg_temp.uid(60);
SELECT is(pg_temp.upsert(53, 1, pg_temp.with_optional('12', '4'))->>'revision', '2', 'shared entry can be edited');
SELECT results_eq($$SELECT value_num FROM app_private.group_metric_contributions(pg_temp.uid(61))$$,
  $$VALUES (4::numeric)$$, 'only the previously shared metric remains bound after editing');
SELECT ok((SELECT g.access_epoch > p.access_epoch FROM app_data.groups g CROSS JOIN pre_edit_epoch p
  WHERE g.id = pg_temp.uid(60)), 'shared edit advances the group read epoch');
SELECT is(pg_temp.upsert(54, 2, pg_temp.manual_record('12', 34))->>'revision', '3',
  'removing an optional shared metric saves the private entry');
SELECT ok((SELECT revoked_at IS NOT NULL FROM app_data.entry_shares WHERE entry_id = pg_temp.uid(34)),
  'removing the last shared metric revokes its share');
SELECT is_empty($$SELECT * FROM app_private.group_metric_contributions(pg_temp.uid(61))$$,
  'remaining private metrics cannot replace a deleted shared value');

SELECT * FROM finish();
ROLLBACK;
