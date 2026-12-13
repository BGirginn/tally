BEGIN;
CREATE EXTENSION IF NOT EXISTS pgtap WITH SCHEMA extensions;
SET LOCAL search_path = extensions, pg_catalog;

SELECT plan(30);
SELECT results_eq(
  $$SELECT * FROM app_private.split_timer_segment('2026-12-09 20:59:59Z',
    '2026-12-09 21:00:01Z', 2001, 'Europe/Istanbul') ORDER BY 1$$,
  $$VALUES (DATE '2026-12-09', 1001::bigint), (DATE '2026-12-10', 1000::bigint)$$,
  'remainder tie goes to the earlier slice and total stays exact'
);
SELECT results_eq(
  $$SELECT * FROM app_private.split_timer_segment('2026-11-01 05:30:00Z',
    '2026-11-01 06:30:00Z', 3600000, 'America/New_York')$$,
  $$VALUES (DATE '2026-11-01', 3600000::bigint)$$,
  'repeated wall hour preserves the full measured time'
);
SELECT results_eq(
  $$SELECT * FROM app_private.split_timer_segment('1987-10-25 02:59Z',
    '1987-10-25 04:01Z', 3720000, 'America/Goose_Bay') ORDER BY 1$$,
  $$VALUES (DATE '1987-10-24', 3600000::bigint), (DATE '1987-10-25', 120000::bigint)$$,
  'midnight rollback can revisit the previous date'
);
SELECT results_eq(
  $$SELECT * FROM app_private.split_timer_segment('2011-12-30 09:50Z',
    '2011-12-30 10:10Z', 1200000, 'Pacific/Apia') ORDER BY 1$$,
  $$VALUES (DATE '2011-12-29', 600000::bigint), (DATE '2011-12-31', 600000::bigint)$$,
  'calendar skip has no invented contribution on the missing date'
);
SELECT throws_ok(
  $$SELECT * FROM app_private.split_timer_segment('2026-12-09 20:59:59Z',
    '2026-12-09 21:00:01Z', 4001, 'Europe/Istanbul')$$,
  '22023', NULL, 'clock differences above tolerance require correction'
);

INSERT INTO auth.users (id) VALUES ('00000000-0000-4000-8000-000000000601');
INSERT INTO app_data.profiles (id, display_name, tz, locale)
VALUES ('00000000-0000-4000-8000-000000000601', 'Rollup fixture', 'UTC', 'en');
INSERT INTO app_data.trackers (id, scope, owner_user_id, name)
VALUES ('00000000-0000-4000-8000-000000000610', 'user', '00000000-0000-4000-8000-000000000601', 'Fixture');
INSERT INTO app_data.metrics (id, tracker_id, key, kind, dimension_key)
SELECT id::uuid, '00000000-0000-4000-8000-000000000610', key, kind::app_data.metric_kind, dimension
FROM (VALUES
  ('00000000-0000-4000-8000-000000000611', 'pages', 'number', 'pages'),
  ('00000000-0000-4000-8000-000000000612', 'finished', 'boolean', 'boolean'),
  ('00000000-0000-4000-8000-000000000613', 'seconds', 'duration', 'duration')
) AS fixture(id, key, kind, dimension);
INSERT INTO app_data.metric_revisions (tracker_id, metric_id, revision, kind, label, precision)
SELECT tracker_id, id, 1, kind, key, CASE WHEN kind = 'boolean' THEN 0 ELSE 3 END FROM app_data.metrics;

INSERT INTO app_data.entries (user_id, id, tracker_id, occurred_at, tz, utc_offset_minutes, local_date, source, trust)
SELECT '00000000-0000-4000-8000-000000000601', id::uuid, '00000000-0000-4000-8000-000000000610',
       occurred_at::timestamptz, 'Europe/Istanbul', 180, day::date, source::app_data.entry_source, trust
FROM (VALUES
  ('00000000-0000-4000-8000-000000000621', '2026-12-09 08:00Z', '2026-12-09', 'manual', 1),
  ('00000000-0000-4000-8000-000000000622', '2026-12-09 08:00Z', '2026-12-09', 'manual', 1),
  ('00000000-0000-4000-8000-000000000623', '2026-12-11 08:00Z', '2026-12-11', 'manual', 1),
  ('00000000-0000-4000-8000-000000000624', '2026-12-09 21:10Z', '2026-12-10', 'timer', 2),
  ('00000000-0000-4000-8000-000000000625', '2026-12-09 22:10Z', '2026-12-10', 'timer', 1)
) AS fixture(id, occurred_at, day, source, trust);
INSERT INTO app_data.entry_values
  (user_id, entry_id, tracker_id, metric_id, metric_revision, kind, value_num, value_bool)
SELECT e.user_id, e.id, e.tracker_id, m.id, 1, m.kind, v, b
FROM (VALUES
  ('621', 'pages', 0::numeric, NULL::boolean),
  ('622', 'pages', 3, NULL),
  ('623', 'pages', 9, NULL),
  ('621', 'finished', NULL, false),
  ('622', 'finished', NULL, true),
  ('624', 'seconds', 1200, NULL),
  ('625', 'seconds', 49, NULL)
) AS fixture(entry_suffix, key, v, b)
JOIN app_data.entries e ON right(e.id::text, 3) = entry_suffix
JOIN app_data.metrics m ON m.tracker_id = e.tracker_id AND m.key = fixture.key;

INSERT INTO app_data.timer_segments (user_id, entry_id, ordinal, started_at, ended_at, elapsed_ms)
SELECT e.user_id, e.id, ordinal, started_at::timestamptz, ended_at::timestamptz, elapsed
FROM (VALUES
  ('624', 0, '2026-12-09 20:50Z', '2026-12-09 21:05Z', 900000),
  ('624', 1, '2026-12-09 21:06Z', '2026-12-09 21:11Z', 300000),
  ('625', 0, '2026-12-09 20:59Z', '2026-12-09 21:01Z', 49000)
) AS fixture(entry_suffix, ordinal, started_at, ended_at, elapsed)
JOIN app_data.entries e ON right(e.id::text, 3) = entry_suffix;
SET CONSTRAINTS ALL IMMEDIATE;

SET LOCAL "request.jwt.claim.sub" = '00000000-0000-4000-8000-000000000601';
SET LOCAL "request.jwt.claims" = '{"sub":"00000000-0000-4000-8000-000000000601","role":"authenticated"}';
CREATE VIEW pg_temp.daily AS
SELECT d.*, m.key
FROM app_private.personal_daily_rollup('00000000-0000-4000-8000-000000000610',
    DATE '2026-12-09', DATE '2026-12-12') d
JOIN app_data.metrics m ON m.id = d.metric_id;

SELECT results_eq(
  $$SELECT day, observed_count, sum_num, min_num, max_num, last_num FROM pg_temp.daily WHERE key = 'pages' ORDER BY 1$$,
  $$VALUES (DATE '2026-12-09', 2::bigint, 3::numeric, 0::numeric, 3::numeric, 3::numeric),
           (DATE '2026-12-11', 1::bigint, 9::numeric, 9::numeric, 9::numeric, 9::numeric)$$,
  'zero is observed, missing day is absent and ties use the entry identifier'
);
SELECT results_eq(
  $$SELECT observed_count, true_count, active_count, sum_num FROM pg_temp.daily WHERE key = 'finished'$$,
  $$VALUES (2::bigint, 1::bigint, 1::bigint, NULL::numeric)$$,
  'false counts as an observation with no positive contribution'
);
SELECT results_eq(
  $$SELECT day, observed_count, sum_num, min_num, max_num FROM pg_temp.daily WHERE key = 'seconds' ORDER BY 1$$,
  $$VALUES (DATE '2026-12-09', 1::bigint, 600::numeric, 600::numeric, 600::numeric),
           (DATE '2026-12-10', 2::bigint, 649::numeric, 49::numeric, 600::numeric)$$,
  'timer segments count once per entry and invalid fragments fall back to the recorded value'
);
SELECT is(
  (SELECT sum(sum_num) FROM app_private.personal_daily_rollup('00000000-0000-4000-8000-000000000610',
    DATE '2026-12-09', DATE '2026-12-10') WHERE metric_id = '00000000-0000-4000-8000-000000000613'),
  600::numeric, 'a clipped window still receives the exact allocation from a timer ending outside it'
);
SELECT throws_ok(
  $$SELECT * FROM app_private.personal_daily_rollup('00000000-0000-4000-8000-000000000610',
    DATE '2026-12-09', DATE '2026-12-09')$$,
  '22023', NULL, 'empty date intervals are rejected'
);
SELECT ok(NOT has_function_privilege('authenticated',
  'app_private.personal_daily_rollup(uuid,date,date)', 'EXECUTE'), 'client has no direct execution grant');
SELECT ok(NOT has_function_privilege('service_role',
  'app_private.personal_daily_rollup(uuid,date,date)', 'EXECUTE'), 'service role has no implicit execution grant');

UPDATE app_data.entry_values SET value_num = 6 WHERE right(entry_id::text, 3) = '623';
SELECT is((SELECT sum_num FROM pg_temp.daily WHERE key = 'pages' AND day = DATE '2026-12-11'),
  6::numeric, 'historical edit immediately replaces the previous sum');
UPDATE app_data.entries SET deleted_at = now() WHERE right(id::text, 3) = '623';
SELECT is_empty($$SELECT 1 FROM pg_temp.daily WHERE day = DATE '2026-12-11'$$,
  'historical tombstone immediately removes the observation');
UPDATE app_data.profiles SET tz = 'America/New_York';
SELECT is((SELECT sum_num FROM pg_temp.daily WHERE key = 'seconds' AND day = DATE '2026-12-09'),
  600::numeric, 'profile timezone changes leave historical timer buckets attached to the entry zone');
SET LOCAL "request.jwt.claim.sub" = '00000000-0000-4000-8000-000000000602';
SET LOCAL "request.jwt.claims" = '{"sub":"00000000-0000-4000-8000-000000000602","role":"authenticated"}';
SELECT is_empty($$SELECT * FROM pg_temp.daily$$, 'different principal receives no data from the private query');

SET LOCAL "request.jwt.claim.sub" = '00000000-0000-4000-8000-000000000601';
SET LOCAL "request.jwt.claims" = '{"sub":"00000000-0000-4000-8000-000000000601","role":"authenticated"}';

CREATE FUNCTION pg_temp.add_goal(goal uuid, measurement uuid, aggregation app_data.goal_aggregation,
  kind app_data.metric_kind, period app_data.goal_period, target numeric)
RETURNS void LANGUAGE plpgsql AS $$
BEGIN
  INSERT INTO app_data.goals (id, tracker_id, scope)
  VALUES (goal, '00000000-0000-4000-8000-000000000610', 'user');
  INSERT INTO app_data.goal_revisions (
    goal_id, tracker_id, scope, revision, metric_id, metric_revision, kind, aggregation, comparator,
    target, period, repeats, starts_on, effective_on, tz, week_start
  )
  VALUES (goal, '00000000-0000-4000-8000-000000000610', 'user', 1, measurement, 1, kind, aggregation,
    'gte', target, period, true, DATE '2026-12-09', DATE '2026-12-09', 'Europe/Istanbul', 1);
END;
$$;

SELECT pg_temp.add_goal('00000000-0000-4000-8000-000000000631', '00000000-0000-4000-8000-000000000611',
  'sum', 'number', 'day', 3);
SELECT pg_temp.add_goal('00000000-0000-4000-8000-000000000632', '00000000-0000-4000-8000-000000000613',
  'avg', 'duration', 'week', 100);
SELECT pg_temp.add_goal('00000000-0000-4000-8000-000000000633', '00000000-0000-4000-8000-000000000612',
  'count_days', 'boolean', 'week', 1);
SELECT throws_ok(
  $$SELECT pg_temp.add_goal('00000000-0000-4000-8000-000000000634', '00000000-0000-4000-8000-000000000612',
    'sum', 'boolean', 'day', 1)$$, '23514', NULL, 'boolean observations cannot be used in numeric sum goals');
SELECT throws_ok(
  $$SELECT pg_temp.add_goal('00000000-0000-4000-8000-000000000634', '00000000-0000-4000-8000-000000000613',
    'avg', 'number', 'day', 1)$$, '23503', NULL, 'a target is tied to the actual metric kind');
SELECT throws_ok($$UPDATE app_data.goal_revisions SET target = 2$$, '55000', NULL,
  'a definition cannot rewrite its historical revision');
SELECT ok(NOT has_table_privilege('authenticated', 'app_data.goal_revisions', 'SELECT'),
  'raw goal history is private');

SELECT results_eq(
  $$SELECT value, has_data, status FROM app_private.goal_progress(
    '00000000-0000-4000-8000-000000000631', DATE '2026-12-09', '2026-12-09 21:00Z')$$,
  $$VALUES (3::numeric, true, 'completed'::text)$$,
  'a personal goal closes at midnight in its stored zone');
SELECT results_eq(
  $$SELECT value, has_data, status FROM app_private.goal_progress(
    '00000000-0000-4000-8000-000000000631', DATE '2026-12-10', '2026-12-11 08:00Z')$$,
  $$VALUES (0::numeric, false, 'no_data'::text)$$,
  'a missing day is not treated as an observed zero');
SELECT is(
  (SELECT value FROM app_private.goal_progress(
    '00000000-0000-4000-8000-000000000632', DATE '2026-12-09', '2026-12-14 12:00Z')),
  624.5::numeric, 'period average counts the timer once and uses both day fragments');
SELECT is(
  (SELECT value FROM app_private.goal_progress(
    '00000000-0000-4000-8000-000000000633', DATE '2026-12-09', '2026-12-14 12:00Z')),
  1::numeric, 'distinct boolean days count true even when false is also present');
CREATE FUNCTION pg_temp.revise_goal(target_goal uuid, next_revision integer, effective date, next_target numeric)
RETURNS void LANGUAGE sql AS $$
  INSERT INTO app_data.goal_revisions (goal_id, tracker_id, scope, revision, metric_id, metric_revision,
    kind, aggregation, comparator, target, period, repeats, starts_on, effective_on, tz, week_start)
  SELECT goal_id, tracker_id, scope, next_revision, metric_id, metric_revision,
    kind, aggregation, comparator, next_target, period, repeats, starts_on, effective, tz, week_start
  FROM app_data.goal_revisions WHERE goal_id = target_goal AND revision = 1;
$$;
SELECT pg_temp.revise_goal('00000000-0000-4000-8000-000000000631', 2, DATE '2026-12-10', 10);
SELECT throws_ok(
  $$SELECT pg_temp.revise_goal('00000000-0000-4000-8000-000000000631', 3, DATE '2026-12-09', 1)$$,
  '23514', NULL, 'a new revision cannot go back before the active revision');
SELECT throws_ok(
  $$SELECT pg_temp.revise_goal('00000000-0000-4000-8000-000000000633', 2, DATE '2026-12-10', 3)$$,
  '23514', NULL, 'a new revision cannot begin in the middle of an existing period');
SELECT is((SELECT status FROM app_private.goal_progress(
  '00000000-0000-4000-8000-000000000631', DATE '2026-12-09', '2026-12-11 08:00Z')),
  'completed', 'a newer threshold leaves the earlier closed window unchanged');
SELECT ok(NOT has_function_privilege('authenticated', 'app_private.goal_progress(uuid,date,timestamptz)', 'EXECUTE'),
  'caller cannot sidestep API checks and choose the goal evaluation clock');
UPDATE app_data.entries SET deleted_at = now() WHERE right(id::text, 3) = '622';
SELECT results_eq(
  $$SELECT value, has_data, status FROM app_private.goal_progress(
    '00000000-0000-4000-8000-000000000633', DATE '2026-12-09', '2026-12-14 12:00Z')$$,
  $$VALUES (0::numeric, true, 'failed'::text)$$, 'a true deletion recomputes the closed result; false is still observed');
SET LOCAL "request.jwt.claim.sub" = '00000000-0000-4000-8000-000000000602';
SET LOCAL "request.jwt.claims" = '{"sub":"00000000-0000-4000-8000-000000000602","role":"authenticated"}';
SELECT is_empty($$SELECT * FROM app_private.goal_progress(
  '00000000-0000-4000-8000-000000000631', DATE '2026-12-09', '2026-12-09 21:00Z')$$,
  'a nonowner cannot see personal goal progress');

SELECT * FROM finish();
ROLLBACK;
