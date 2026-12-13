BEGIN;
CREATE EXTENSION IF NOT EXISTS pgtap WITH SCHEMA extensions;
SET LOCAL search_path = extensions, pg_catalog;

SELECT plan(13);
SELECT has_table('app_data', 'trackers', 'private tracker definitions exist');
SELECT has_table('app_data', 'metric_revisions', 'definitions retain revisions');
SELECT is(
  (SELECT array_agg(enumlabel::text ORDER BY enumsortorder)
    FROM pg_enum WHERE enumtypid = 'app_data.metric_kind'::regtype),
  ARRAY['number', 'counter', 'duration', 'distance', 'mass',
    'energy', 'boolean', 'category', 'text', 'datetime'],
  'the database exposes the ten MVP metric kinds'
);
SELECT ok(
  NOT has_table_privilege('authenticated', 'app_data.metric_revisions', 'SELECT'),
  'configured clients have no raw revision access'
);
SELECT is(
  (SELECT count(*)::integer FROM pg_class
    WHERE oid IN ('app_data.trackers'::regclass, 'app_data.metrics'::regclass,
      'app_data.metric_revisions'::regclass)
      AND relrowsecurity AND relforcerowsecurity),
  3, 'tenant catalog tables have forced RLS'
);

INSERT INTO auth.users (id) VALUES ('00000000-0000-4000-8000-000000000101');
INSERT INTO app_data.profiles (id, display_name, tz, locale)
VALUES ('00000000-0000-4000-8000-000000000101', 'Catalog fixture', 'UTC', 'tr');
INSERT INTO app_data.trackers (id, scope, owner_user_id, name)
VALUES ('00000000-0000-4000-8000-000000000110', 'user', '00000000-0000-4000-8000-000000000101', 'Reading'),
       ('00000000-0000-4000-8000-000000000120', 'user', '00000000-0000-4000-8000-000000000101', 'Walking');
INSERT INTO app_data.metrics (id, tracker_id, key, kind, dimension_key)
VALUES ('00000000-0000-4000-8000-000000000111', '00000000-0000-4000-8000-000000000110', 'pages', 'number', 'pages'),
       ('00000000-0000-4000-8000-000000000121', '00000000-0000-4000-8000-000000000120', 'meters', 'distance', 'distance');
INSERT INTO app_data.metric_revisions
  (tracker_id, metric_id, revision, kind, label, precision, min_value, max_value)
VALUES ('00000000-0000-4000-8000-000000000110', '00000000-0000-4000-8000-000000000111',
        1, 'number', 'Pages', 2, 0.01, 90071992547409.91),
       ('00000000-0000-4000-8000-000000000110', '00000000-0000-4000-8000-000000000111',
        2, 'number', 'Pages read', 2, 0.01, 90071992547409.91);
SELECT results_eq(
  $$SELECT label FROM app_data.metric_revisions ORDER BY revision$$,
  $$VALUES ('Pages'::text), ('Pages read'::text)$$, 'revisions preserve earlier labels'
);
SELECT throws_ok(
  $$UPDATE app_data.metric_revisions SET label = 'Changed' WHERE revision = 1$$,
  '55000', NULL, 'published metric revisions are immutable'
);
SELECT throws_ok(
  $$UPDATE app_data.metrics SET dimension_key = 'chapters' WHERE key = 'pages'$$,
  '55000', NULL, 'a changed dimension requires a different metric identity'
);
SELECT throws_ok(
  $$INSERT INTO app_data.trackers (scope, owner_user_id, group_id, name)
    VALUES ('group', '00000000-0000-4000-8000-000000000101',
      '00000000-0000-4000-8000-000000000130', 'Mixed ownership')$$,
  '23514', NULL, 'tracker ownership has exactly one scope'
);
SELECT throws_ok(
  $$INSERT INTO app_data.metric_revisions (tracker_id, metric_id, revision, kind, label, precision)
    VALUES ('00000000-0000-4000-8000-000000000120', '00000000-0000-4000-8000-000000000111', 3, 'number', 'Crossed', 2)$$,
  '23503', NULL, 'revision cannot borrow a metric from a different tracker'
);
SELECT throws_ok(
  $$INSERT INTO app_data.metric_revisions (tracker_id, metric_id, revision, kind, label, precision)
    VALUES ('00000000-0000-4000-8000-000000000110', '00000000-0000-4000-8000-000000000111', 3, 'distance', 'Changed type', 2)$$,
  '23503', NULL, 'a new kind requires a different metric identity'
);
SELECT throws_ok(
  $$INSERT INTO app_data.metric_revisions (tracker_id, metric_id, revision, kind, label, precision, min_value)
    VALUES ('00000000-0000-4000-8000-000000000110', '00000000-0000-4000-8000-000000000111', 3, 'number', 'Overprecision', 2, 0.001)$$,
  '23514', NULL, 'too much precision is rejected without rounding'
);
SELECT is(
  (SELECT unit_code FROM app_data.metric_units WHERE kind = 'distance'),
  'm', 'distance uses metres as its canonical unit'
);

SELECT * FROM finish();
ROLLBACK;
