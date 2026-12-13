BEGIN;
CREATE EXTENSION IF NOT EXISTS pgtap WITH SCHEMA extensions;
SET LOCAL search_path = extensions, pg_catalog;

SELECT plan(28);
SELECT has_table('app_data', 'entries', 'private entries exist');
SELECT has_table('app_data', 'entry_values', 'entry values are stored by type');
SELECT has_table('app_data', 'timer_segments', 'timer segments exist');
SELECT ok(NOT has_table_privilege('authenticated', 'app_data.entries', 'SELECT'),
  'signed-in clients have no direct entry access');

INSERT INTO auth.users (id)
VALUES ('00000000-0000-4000-8000-000000000201'),
       ('00000000-0000-4000-8000-000000000202');
INSERT INTO app_data.profiles (id, display_name, tz, locale)
VALUES ('00000000-0000-4000-8000-000000000201', 'Writer fixture', 'UTC', 'tr'),
       ('00000000-0000-4000-8000-000000000202', 'Other fixture', 'UTC', 'en');
INSERT INTO app_data.trackers (id, scope, owner_user_id, name)
VALUES ('00000000-0000-4000-8000-000000000210', 'user', '00000000-0000-4000-8000-000000000201', 'Reading'),
       ('00000000-0000-4000-8000-000000000220', 'user', '00000000-0000-4000-8000-000000000202', 'Walking');

INSERT INTO app_data.metrics (id, tracker_id, key, kind, dimension_key)
VALUES ('00000000-0000-4000-8000-000000000211', '00000000-0000-4000-8000-000000000210', 'pages', 'number', 'pages'),
       ('00000000-0000-4000-8000-000000000212', '00000000-0000-4000-8000-000000000210', 'finished', 'boolean', 'boolean'),
       ('00000000-0000-4000-8000-000000000221', '00000000-0000-4000-8000-000000000220', 'minutes', 'duration', 'duration');
INSERT INTO app_data.metric_revisions
  (tracker_id, metric_id, revision, kind, label, precision, min_value, max_value, required)
VALUES ('00000000-0000-4000-8000-000000000210', '00000000-0000-4000-8000-000000000211', 1, 'number', 'Pages', 2, 0, 90071992547409.91, true),
       ('00000000-0000-4000-8000-000000000210', '00000000-0000-4000-8000-000000000212', 1, 'boolean', 'Finished', 0, NULL, NULL, false),
       ('00000000-0000-4000-8000-000000000220', '00000000-0000-4000-8000-000000000221', 1, 'duration', 'Seconds', 3, 0, NULL, true);

CREATE FUNCTION pg_temp.example_entry(owner_id uuid, tracker_id uuid, entry_id uuid)
RETURNS void LANGUAGE sql AS $$
  INSERT INTO app_data.entries (user_id, tracker_id, id, occurred_at, tz, utc_offset_minutes, local_date)
  VALUES (owner_id, tracker_id, entry_id, '2026-12-09T22:00:00Z', 'Europe/Istanbul', 180, '2026-12-10')
$$;

SELECT pg_temp.example_entry(
  '00000000-0000-4000-8000-000000000201', '00000000-0000-4000-8000-000000000210',
  '00000000-0000-4000-8000-000000000250'
);
INSERT INTO app_data.entry_values (user_id, tracker_id, entry_id, metric_id, metric_revision, kind, value_num)
VALUES ('00000000-0000-4000-8000-000000000201', '00000000-0000-4000-8000-000000000210',
        '00000000-0000-4000-8000-000000000250', '00000000-0000-4000-8000-000000000211',
        1, 'number', 90071992547409.91);
INSERT INTO app_data.entry_values (user_id, tracker_id, entry_id, metric_id, metric_revision, kind, value_bool)
VALUES ('00000000-0000-4000-8000-000000000201', '00000000-0000-4000-8000-000000000210',
        '00000000-0000-4000-8000-000000000250', '00000000-0000-4000-8000-000000000212',
        1, 'boolean', false);
SET CONSTRAINTS ALL IMMEDIATE;
SET CONSTRAINTS ALL DEFERRED;

SELECT is((SELECT value_num::text FROM app_data.entry_values WHERE kind = 'number'),
  '90071992547409.91', 'largest legacy amount keeps its exact value');
SELECT is((SELECT value_bool FROM app_data.entry_values WHERE kind = 'boolean'),
  false, 'an observed false is stored');
SELECT is((SELECT local_date FROM app_data.entries),
  DATE '2026-12-10', 'the occurrence offset assigns the correct local day');
SELECT throws_ok(
  $$SELECT pg_temp.example_entry('00000000-0000-4000-8000-000000000201',
    '00000000-0000-4000-8000-000000000220', '00000000-0000-4000-8000-000000000251')$$,
  '23503', NULL, 'an account cannot put a record under a different owner'
);
SELECT throws_ok(
  $$UPDATE app_data.entries SET local_date = DATE '2026-12-09'$$,
  '23514', NULL, 'local day must agree with the pinned occurrence offset'
);
SELECT throws_ok(
  $$UPDATE app_data.entry_values SET value_text = 'duplicate' WHERE kind = 'number'$$,
  '23514', NULL, 'a typed record stores exactly one value'
);
SELECT throws_ok(
  $$UPDATE app_data.entry_values SET value_num = 1.001 WHERE kind = 'number'$$,
  '23514', NULL, 'precision is checked without rounding'
);
SELECT throws_ok(
  $$UPDATE app_data.entry_values SET value_num = 90071992547409.92 WHERE kind = 'number'$$,
  '23514', NULL, 'the pinned revision maximum is enforced'
);
SELECT throws_ok(
  $$UPDATE app_data.entry_values SET metric_id = '00000000-0000-4000-8000-000000000221', kind = 'duration'
    WHERE kind = 'number'$$,
  '23503', NULL, 'an entry cannot use a metric revision from another tracker'
);
SELECT throws_ok(
  $test$DO $inner$ BEGIN
      DELETE FROM app_data.entry_values WHERE kind = 'number';
      SET CONSTRAINTS ALL IMMEDIATE;
    END $inner$$test$,
  '23514', NULL, 'the final transaction must include required metrics'
);
SELECT throws_ok(
  $test$DO $inner$ BEGIN
    DELETE FROM app_data.entries WHERE id = '00000000-0000-4000-8000-000000000250';
    PERFORM pg_temp.example_entry('00000000-0000-4000-8000-000000000201',
      '00000000-0000-4000-8000-000000000210', '00000000-0000-4000-8000-000000000250');
  END $inner$$test$,
  '23505', NULL, 'hard deletion cannot free an issued record id'
);
SELECT throws_ok(
  $test$DO $inner$ BEGIN
    UPDATE app_data.entries SET deleted_at = now();
    UPDATE app_data.entries SET deleted_at = NULL;
  END $inner$$test$,
  '55000', NULL, 'soft deletion cannot be reversed by a stale write'
);
SELECT throws_ok(
  $$INSERT INTO app_data.metric_revisions (tracker_id, metric_id, revision, kind, label, precision)
    VALUES ('00000000-0000-4000-8000-000000000210', '00000000-0000-4000-8000-000000000211',
      2, 'number', 'New precision', 1)$$,
  '23514', NULL, 'a used tracker version cannot receive a later metric revision'
);
UPDATE app_data.trackers SET version = 2 WHERE id = '00000000-0000-4000-8000-000000000210';
INSERT INTO app_data.metric_revisions (tracker_id, metric_id, revision, tracker_version, kind, label, precision)
VALUES ('00000000-0000-4000-8000-000000000210', '00000000-0000-4000-8000-000000000211',
        2, 2, 'number', 'New precision', 1);
SELECT is(
  (SELECT metric_revision FROM app_data.entry_values WHERE kind = 'number'),
  1, 'a published change leaves existing entries tied to their original revision'
);

SELECT pg_temp.example_entry(
  '00000000-0000-4000-8000-000000000202', '00000000-0000-4000-8000-000000000220',
  '00000000-0000-4000-8000-000000000252'
);
UPDATE app_data.entries SET source = 'timer' WHERE id = '00000000-0000-4000-8000-000000000252';
INSERT INTO app_data.entry_values (user_id, tracker_id, entry_id, metric_id, metric_revision, kind, value_num)
VALUES ('00000000-0000-4000-8000-000000000202', '00000000-0000-4000-8000-000000000220',
        '00000000-0000-4000-8000-000000000252', '00000000-0000-4000-8000-000000000221', 1, 'duration', 120);
SELECT throws_ok('SET CONSTRAINTS ALL IMMEDIATE', '23514', NULL,
  'a timer entry needs at least one segment at commit');
INSERT INTO app_data.timer_segments (user_id, entry_id, ordinal, started_at, ended_at, elapsed_ms)
VALUES ('00000000-0000-4000-8000-000000000202', '00000000-0000-4000-8000-000000000252',
        0, '2026-12-09T22:00:00Z', '2026-12-09T22:01:00Z', 60000),
       ('00000000-0000-4000-8000-000000000202', '00000000-0000-4000-8000-000000000252',
        1, '2026-12-09T22:02:00Z', '2026-12-09T22:03:00Z', 60000);
SET CONSTRAINTS ALL IMMEDIATE;
SET CONSTRAINTS ALL DEFERRED;
SELECT is((SELECT sum(elapsed_ms) FROM app_data.timer_segments), 120000::bigint,
  'timer segments preserve elapsed milliseconds including across a pause');
SELECT throws_ok(
  $test$DO $inner$ BEGIN
    UPDATE app_data.timer_segments SET started_at = '2026-12-09T22:00:30Z' WHERE ordinal = 1;
    SET CONSTRAINTS ALL IMMEDIATE;
  END $inner$$test$,
  '23514', NULL, 'timer segments must not overlap in ordinal order'
);
SELECT throws_ok(
  $test$DO $inner$ BEGIN
    UPDATE app_data.timer_segments SET ordinal = 2 WHERE ordinal = 1;
    SET CONSTRAINTS ALL IMMEDIATE;
  END $inner$$test$,
  '23514', NULL, 'timer segments cannot skip ordinals'
);
SELECT throws_ok(
  $$INSERT INTO app_data.entries (user_id, tracker_id, id, tracker_version, occurred_at, tz, utc_offset_minutes, local_date)
    VALUES ('00000000-0000-4000-8000-000000000201', '00000000-0000-4000-8000-000000000210',
      '00000000-0000-4000-8000-000000000299', 3, '2026-12-09T22:00:00Z', 'UTC', 0, '2026-12-09')$$,
  '23514', NULL, 'an entry cannot use a tracker version that has not been published'
);
SELECT is(
  (SELECT count(*) FROM app_private.entity_graveyard WHERE entity_id = '00000000-0000-4000-8000-000000000299'),
  0::bigint, 'a failed insert does not reserve the record ID'
);

INSERT INTO app_data.trackers (id, scope, owner_user_id, name)
VALUES ('00000000-0000-4000-8000-000000000230', 'user',
        '00000000-0000-4000-8000-000000000201', 'All metric kinds');
INSERT INTO app_data.metrics (id, tracker_id, key, kind, dimension_key)
SELECT ('00000000-0000-4000-8000-0000000003' || lpad(position::text, 2, '0'))::uuid,
       '00000000-0000-4000-8000-000000000230', kind::text, kind, kind::text
FROM unnest(enum_range(NULL::app_data.metric_kind)) WITH ORDINALITY AS kinds(kind, position);
INSERT INTO app_data.metric_revisions
  (tracker_id, metric_id, revision, kind, label, category_options)
SELECT tracker_id, id, 1, kind, kind::text,
       CASE WHEN kind = 'category' THEN ARRAY['easy', 'hard'] END
FROM app_data.metrics WHERE tracker_id = '00000000-0000-4000-8000-000000000230';
SELECT pg_temp.example_entry(
  '00000000-0000-4000-8000-000000000201', '00000000-0000-4000-8000-000000000230',
  '00000000-0000-4000-8000-000000000253'
);
INSERT INTO app_data.entry_values
  (user_id, tracker_id, entry_id, metric_id, metric_revision, kind, value_num, value_bool, value_text, value_at)
SELECT '00000000-0000-4000-8000-000000000201', tracker_id, '00000000-0000-4000-8000-000000000253',
       id, 1, kind,
       CASE WHEN kind IN ('number', 'counter', 'duration', 'distance', 'mass', 'energy') THEN 1 END,
       CASE WHEN kind = 'boolean' THEN true END,
       CASE kind WHEN 'text' THEN '' WHEN 'category' THEN 'easy' END,
       CASE WHEN kind = 'datetime' THEN TIMESTAMPTZ '2026-12-09T22:00:00Z' END
FROM app_data.metrics WHERE tracker_id = '00000000-0000-4000-8000-000000000230';
SET CONSTRAINTS ALL IMMEDIATE;
SET CONSTRAINTS ALL DEFERRED;
SELECT is(
  (SELECT count(*) FROM app_data.entry_values WHERE entry_id = '00000000-0000-4000-8000-000000000253'),
  10::bigint, 'every MVP metric kind can be stored in one record'
);
SELECT throws_ok(
  $$UPDATE app_data.entry_values SET value_text = 'unknown' WHERE kind = 'category'$$,
  '23514', NULL, 'category values must use a key from the pinned revision'
);
SELECT throws_ok(
  $$UPDATE app_data.entry_values SET value_at = 'infinity' WHERE kind = 'datetime'$$,
  '23514', NULL, 'datetime values must be finite instants'
);
DELETE FROM auth.users WHERE id = '00000000-0000-4000-8000-000000000201';
SELECT is(
  (SELECT count(*) FROM app_private.entity_graveyard WHERE user_id = '00000000-0000-4000-8000-000000000201'),
  0::bigint, 'account deletion removes the reserved identifiers'
);

SELECT * FROM finish();
ROLLBACK;
