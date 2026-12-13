BEGIN;
CREATE EXTENSION IF NOT EXISTS pgtap WITH SCHEMA extensions;
SET LOCAL search_path = extensions, pg_catalog;
SELECT plan(12);

CREATE FUNCTION pg_temp.fixture_id(n integer) RETURNS uuid LANGUAGE sql IMMUTABLE AS $$
  SELECT ('00000000-0000-4000-8000-' || lpad((700 + n)::text, 12, '0'))::uuid;
$$;

CREATE FUNCTION pg_temp.sign_in(n integer) RETURNS void LANGUAGE plpgsql AS $$
BEGIN
  PERFORM set_config('request.jwt.claim.sub', pg_temp.fixture_id(n)::text, true);
  PERFORM set_config('request.jwt.claims',
    jsonb_build_object('sub', pg_temp.fixture_id(n), 'role', 'authenticated')::text, true);
END;
$$;

INSERT INTO auth.users (id) SELECT pg_temp.fixture_id(n) FROM generate_series(1, 5) n;
INSERT INTO app_data.profiles (id, display_name, tz, locale)
SELECT pg_temp.fixture_id(n), 'Rollup fixture', 'UTC', 'en' FROM generate_series(1, 5) n;
INSERT INTO app_data.groups (id, owner_user_id, name, tz)
VALUES (pg_temp.fixture_id(10), pg_temp.fixture_id(4), 'Group rollup', 'Europe/Istanbul');
INSERT INTO app_data.memberships (group_id, user_id, role)
SELECT pg_temp.fixture_id(10), pg_temp.fixture_id(n),
       (CASE WHEN n = 4 THEN 'owner' ELSE 'member' END)::app_data.group_role
FROM generate_series(1, 4) n;

INSERT INTO app_data.trackers (id, scope, owner_user_id, name)
SELECT pg_temp.fixture_id(20 + n), 'user', pg_temp.fixture_id(n), 'Personal' FROM generate_series(1, 3) n;
INSERT INTO app_data.trackers (id, scope, group_id, name)
VALUES (pg_temp.fixture_id(24), 'group', pg_temp.fixture_id(10), 'Group tracker');
INSERT INTO app_data.participations (tracker_id, group_id, user_id)
SELECT pg_temp.fixture_id(24), pg_temp.fixture_id(10), pg_temp.fixture_id(n) FROM generate_series(1, 3) n;
INSERT INTO app_data.metrics (id, tracker_id, key, kind, dimension_key)
SELECT pg_temp.fixture_id(30 + n), pg_temp.fixture_id(20 + n), 'seconds', 'duration', 'duration'
FROM generate_series(1, 4) n;
INSERT INTO app_data.metric_revisions (tracker_id, metric_id, revision, kind, label, precision)
SELECT tracker_id, id, 1, kind, key, 3 FROM app_data.metrics;

INSERT INTO app_data.entries (user_id, id, tracker_id, occurred_at, tz, utc_offset_minutes, local_date, source, trust)
SELECT pg_temp.fixture_id(author), pg_temp.fixture_id(40 + n), pg_temp.fixture_id(20 + author),
       occurred_at::timestamptz, 'UTC', 0, DATE '2026-12-09', source::app_data.entry_source,
       CASE WHEN source = 'timer' THEN 2 ELSE 1 END
FROM (VALUES (1, 1, '2026-12-09 21:10Z', 'timer'), (2, 2, '2026-12-09 21:20Z', 'manual'),
  (3, 3, '2026-12-09 21:30Z', 'manual'), (4, 2, '2026-12-09 20:30Z', 'manual'),
  (5, 2, '2026-12-09 20:40Z', 'manual')) AS fixture(n, author, occurred_at, source);
INSERT INTO app_data.entry_values (user_id, entry_id, tracker_id, metric_id, metric_revision, kind, value_num)
SELECT user_id, id, tracker_id, pg_temp.fixture_id(30 + author), 1, 'duration', amount
FROM (VALUES (1, 1, 1200), (2, 2, 30), (3, 3, 40), (4, 2, 9), (5, 2, 11)) AS fixture(n, author, amount)
JOIN app_data.entries ON id = pg_temp.fixture_id(40 + n);
INSERT INTO app_data.timer_segments (user_id, entry_id, ordinal, started_at, ended_at, elapsed_ms)
VALUES (pg_temp.fixture_id(1), pg_temp.fixture_id(41), 0, '2026-12-09 20:50Z', '2026-12-09 21:10Z', 1200000);
SET CONSTRAINTS ALL IMMEDIATE;
SET CONSTRAINTS ALL DEFERRED;

SELECT pg_temp.sign_in(4);
CREATE TEMP TABLE rollup_mappings AS
SELECT n, app_private.approve_metric_mapping(pg_temp.fixture_id(30 + n), 1, pg_temp.fixture_id(34), 1) AS id
FROM generate_series(1, 3) n;

CREATE FUNCTION pg_temp.share(n integer, author integer) RETURNS uuid LANGUAGE plpgsql AS $$
BEGIN
  PERFORM pg_temp.sign_in(author);
  RETURN app_private.create_entry_share(pg_temp.fixture_id(40 + n), pg_temp.fixture_id(24),
    (SELECT access_epoch FROM app_data.memberships WHERE group_id = pg_temp.fixture_id(10)
      AND user_id = pg_temp.fixture_id(author)),
    ARRAY(SELECT id FROM rollup_mappings WHERE rollup_mappings.n = author));
END;
$$;
SELECT pg_temp.share(1, 1);
SELECT pg_temp.share(2, 2);
SELECT pg_temp.share(3, 3);
SELECT pg_temp.share(4, 2);
SELECT pg_temp.share(5, 2);

SELECT pg_temp.sign_in(4);
CREATE VIEW pg_temp.group_days AS
SELECT * FROM app_private.group_daily_rollup(pg_temp.fixture_id(24), DATE '2026-12-09',
  DATE '2026-12-11', 'Europe/Istanbul');

SELECT results_eq($$SELECT day, sum_num FROM pg_temp.group_days$$,
  $$VALUES (DATE '2026-12-10', 670::numeric)$$,
  'group calendar uses the approved timer slice, and two authors cannot reveal the earlier day');
SELECT results_eq(
  $$SELECT day, sum_num FROM app_private.group_daily_rollup(pg_temp.fixture_id(24),
    DATE '2026-12-09', DATE '2026-12-11', 'UTC')$$,
  $$VALUES (DATE '2026-12-09', 1290::numeric)$$, 'stored window zone is independent from author calendars');
SELECT ok(NOT has_function_privilege('authenticated',
  'app_private.group_daily_rollup(uuid,date,date,text)', 'EXECUTE'), 'authenticated has no direct group rollup grant');
SELECT ok(NOT has_function_privilege('service_role',
  'app_private.visible_group_metric_observations(uuid)', 'EXECUTE'), 'contribution IDs remain in a private helper');

SELECT pg_temp.sign_in(5);
SELECT is_empty($$SELECT * FROM pg_temp.group_days$$, 'nonmember cannot read even a large enough pool');
SELECT pg_temp.sign_in(4);
INSERT INTO app_data.blocks (blocker_id, blocked_id) VALUES (pg_temp.fixture_id(3), pg_temp.fixture_id(4));
SELECT is_empty($$SELECT * FROM pg_temp.group_days$$, 'blocked contributor is removed before the private cohort threshold');
DELETE FROM app_data.blocks WHERE blocker_id = pg_temp.fixture_id(3);

INSERT INTO app_data.goals (id, tracker_id, scope)
VALUES (pg_temp.fixture_id(50), pg_temp.fixture_id(24), 'group'),
       (pg_temp.fixture_id(51), pg_temp.fixture_id(24), 'group');
INSERT INTO app_data.goal_revisions (goal_id, tracker_id, scope, revision, metric_id, metric_revision,
  kind, aggregation, comparator, target, period, repeats, starts_on, effective_on, tz, week_start)
SELECT id, tracker_id, scope, 1, pg_temp.fixture_id(34), 1, 'duration',
       CASE WHEN id = pg_temp.fixture_id(50) THEN 'sum' ELSE 'count_days' END::app_data.goal_aggregation,
       'gte', 1, 'week', true, DATE '2026-12-09', DATE '2026-12-09', 'Europe/Istanbul', 1
FROM app_data.goals;
SELECT is((SELECT value FROM app_private.goal_progress(pg_temp.fixture_id(50),
  DATE '2026-12-10', '2026-12-14 12:00Z')), 1290::numeric,
  'group period sum uses a period-level cohort across different local days');
SELECT is((SELECT value FROM app_private.goal_progress(pg_temp.fixture_id(51),
  DATE '2026-12-10', '2026-12-14 12:00Z')), 2::numeric,
  'pooled active days are a union, not the sum of member days');

UPDATE app_data.entry_values SET value_num = 20 WHERE entry_id = pg_temp.fixture_id(43);
SELECT is((SELECT sum_num FROM pg_temp.group_days), 650::numeric, 'historical edit updates the authorized pool');
SELECT pg_temp.sign_in(3);
SELECT app_private.revoke_entry_share(id) FROM app_data.entry_shares WHERE entry_id = pg_temp.fixture_id(43);
SELECT pg_temp.sign_in(4);
SELECT is_empty($$SELECT * FROM pg_temp.group_days$$, 'revocation removes the value and suppresses the reduced cohort');

SELECT results_eq(
  $$SELECT value, has_data, visibility FROM app_private.goal_progress(pg_temp.fixture_id(50),
    DATE '2026-12-10', '2026-12-14 12:00Z')$$,
  $$VALUES (NULL::numeric, false, 'suppressed'::text)$$,
  'a reduced pool hides the value and observed status');
SELECT pg_temp.sign_in(5);
SELECT is_empty(
  $$SELECT * FROM app_private.goal_progress(pg_temp.fixture_id(50), DATE '2026-12-10', '2026-12-14 12:00Z')$$,
  'nonmember cannot learn a goal or its window through the progress query');

SELECT * FROM finish();
ROLLBACK;
