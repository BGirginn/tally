BEGIN;
CREATE EXTENSION IF NOT EXISTS pgtap WITH SCHEMA extensions;
SET LOCAL search_path = extensions, pg_catalog;

SELECT plan(22);
SELECT has_table('app_data', 'entry_shares', 'private share intents exist');
SELECT has_table('app_data', 'share_metric_bindings', 'selected mappings are explicit');
SELECT ok(NOT has_table_privilege('authenticated', 'app_data.share_metric_bindings', 'SELECT'),
  'client roles cannot read raw metric bindings');
SELECT ok(NOT has_function_privilege('authenticated', 'app_private.group_metric_contributions(uuid)', 'EXECUTE'),
  'client roles cannot execute the internal contribution reader');

INSERT INTO auth.users (id)
VALUES ('00000000-0000-4000-8000-000000000401'), ('00000000-0000-4000-8000-000000000402'),
       ('00000000-0000-4000-8000-000000000403');
INSERT INTO app_data.profiles (id, display_name, tz, locale)
SELECT id, 'Share fixture', 'UTC', 'en'
FROM auth.users WHERE id IN ('00000000-0000-4000-8000-000000000401',
 '00000000-0000-4000-8000-000000000402', '00000000-0000-4000-8000-000000000403');
INSERT INTO app_data.groups (id, owner_user_id, name, tz)
VALUES ('00000000-0000-4000-8000-000000000410', '00000000-0000-4000-8000-000000000402', 'Group A', 'UTC'),
       ('00000000-0000-4000-8000-000000000420', '00000000-0000-4000-8000-000000000403', 'Group B', 'UTC');
INSERT INTO app_data.memberships (group_id, user_id, role)
VALUES ('00000000-0000-4000-8000-000000000410', '00000000-0000-4000-8000-000000000402', 'owner'),
       ('00000000-0000-4000-8000-000000000410', '00000000-0000-4000-8000-000000000401', 'member'),
       ('00000000-0000-4000-8000-000000000420', '00000000-0000-4000-8000-000000000403', 'owner');
INSERT INTO app_data.trackers (id, scope, owner_user_id, group_id, name)
VALUES ('00000000-0000-4000-8000-000000000411', 'user', '00000000-0000-4000-8000-000000000401', NULL, 'Personal'),
       ('00000000-0000-4000-8000-000000000412', 'group', NULL, '00000000-0000-4000-8000-000000000410', 'Target'),
       ('00000000-0000-4000-8000-000000000422', 'group', NULL, '00000000-0000-4000-8000-000000000420', 'Other');
INSERT INTO app_data.participations (tracker_id, group_id, user_id)
VALUES ('00000000-0000-4000-8000-000000000412', '00000000-0000-4000-8000-000000000410',
        '00000000-0000-4000-8000-000000000401');
INSERT INTO app_data.metrics (id, tracker_id, key, kind, dimension_key)
VALUES ('00000000-0000-4000-8000-000000000431', '00000000-0000-4000-8000-000000000411', 'pages', 'number', 'pages'),
       ('00000000-0000-4000-8000-000000000432', '00000000-0000-4000-8000-000000000411', 'private_pages', 'number', 'pages'),
       ('00000000-0000-4000-8000-000000000433', '00000000-0000-4000-8000-000000000411', 'chapters', 'number', 'chapters'),
       ('00000000-0000-4000-8000-000000000434', '00000000-0000-4000-8000-000000000411', 'review_pages', 'number', 'pages'),
       ('00000000-0000-4000-8000-000000000441', '00000000-0000-4000-8000-000000000412', 'pages', 'number', 'pages'),
       ('00000000-0000-4000-8000-000000000442', '00000000-0000-4000-8000-000000000422', 'pages', 'number', 'pages');
INSERT INTO app_data.metric_revisions (tracker_id, metric_id, revision, kind, label, sensitive)
SELECT tracker_id, id, 1, kind, key, key = 'private_pages' FROM app_data.metrics;
INSERT INTO app_data.entries (user_id, tracker_id, id, occurred_at, tz, utc_offset_minutes, local_date, note)
VALUES ('00000000-0000-4000-8000-000000000401', '00000000-0000-4000-8000-000000000411',
        '00000000-0000-4000-8000-000000000450', '2026-12-10T01:00:00Z', 'UTC', 0, '2026-12-10', 'Private note');
INSERT INTO app_data.entry_values (user_id, tracker_id, entry_id, metric_id, metric_revision, kind, value_num)
VALUES ('00000000-0000-4000-8000-000000000401', '00000000-0000-4000-8000-000000000411',
        '00000000-0000-4000-8000-000000000450', '00000000-0000-4000-8000-000000000431', 1, 'number', 12),
       ('00000000-0000-4000-8000-000000000401', '00000000-0000-4000-8000-000000000411',
        '00000000-0000-4000-8000-000000000450', '00000000-0000-4000-8000-000000000432', 1, 'number', 999),
       ('00000000-0000-4000-8000-000000000401', '00000000-0000-4000-8000-000000000411',
        '00000000-0000-4000-8000-000000000450', '00000000-0000-4000-8000-000000000434', 1, 'number', 4);
SET CONSTRAINTS ALL IMMEDIATE;
SET CONSTRAINTS ALL DEFERRED;

CREATE FUNCTION pg_temp.approve(source_id uuid) RETURNS uuid LANGUAGE sql AS $$
  SELECT app_private.approve_metric_mapping(source_id, 1, '00000000-0000-4000-8000-000000000441', 1);
$$;
SET LOCAL request.jwt.claim.sub = '00000000-0000-4000-8000-000000000403';
SET LOCAL request.jwt.claims = '{"sub":"00000000-0000-4000-8000-000000000403","role":"authenticated"}';
SELECT throws_ok(
  $$SELECT pg_temp.approve('00000000-0000-4000-8000-000000000431')$$,
  '42501', NULL, 'an administrator from a different group cannot approve a mapping');
SET LOCAL request.jwt.claim.sub = '00000000-0000-4000-8000-000000000402';
SET LOCAL request.jwt.claims = '{"sub":"00000000-0000-4000-8000-000000000402","role":"authenticated"}';
SELECT throws_ok(
  $$SELECT pg_temp.approve('00000000-0000-4000-8000-000000000432')$$,
  '22023', NULL, 'a sensitive revision cannot be mapped');
SELECT throws_ok(
  $$SELECT pg_temp.approve('00000000-0000-4000-8000-000000000433')$$,
  '22023', NULL, 'a different dimension cannot be mapped');
CREATE TEMP TABLE selected_mapping AS
SELECT pg_temp.approve('00000000-0000-4000-8000-000000000431') AS id;

SET LOCAL request.jwt.claim.sub = '00000000-0000-4000-8000-000000000401';
SET LOCAL request.jwt.claims = '{"sub":"00000000-0000-4000-8000-000000000401","role":"authenticated"}';
CREATE TEMP TABLE selected_epoch AS SELECT access_epoch AS value FROM app_data.memberships
WHERE user_id = '00000000-0000-4000-8000-000000000401';
CREATE FUNCTION pg_temp.share(expected_epoch bigint) RETURNS uuid LANGUAGE sql AS $$
  SELECT app_private.create_entry_share('00000000-0000-4000-8000-000000000450',
    '00000000-0000-4000-8000-000000000412', expected_epoch, ARRAY(SELECT id FROM selected_mapping));
$$;
SELECT throws_ok('SELECT pg_temp.share(0)', '42501', NULL, 'stale membership cannot share an entry');
CREATE TEMP TABLE selected_share AS SELECT pg_temp.share(value) AS id FROM selected_epoch;
SELECT throws_ok('SELECT pg_temp.share(value) FROM selected_epoch',
  '23505', NULL, 'the same entry contributes at most once to a target tracker');
SELECT is((SELECT count(*) FROM app_data.share_metric_bindings), 1::bigint,
  'only the selected metric is bound');

SET LOCAL request.jwt.claim.sub = '00000000-0000-4000-8000-000000000402';
SET LOCAL request.jwt.claims = '{"sub":"00000000-0000-4000-8000-000000000402","role":"authenticated"}';
SELECT results_eq(
  $$SELECT value_num FROM app_private.group_metric_contributions('00000000-0000-4000-8000-000000000412')$$,
  $$VALUES (12::numeric)$$, 'only the selected numeric value is visible to the group');
SET LOCAL request.jwt.claim.sub = '00000000-0000-4000-8000-000000000403';
SET LOCAL request.jwt.claims = '{"sub":"00000000-0000-4000-8000-000000000403","role":"authenticated"}';
SELECT is_empty(
  $$SELECT * FROM app_private.group_metric_contributions('00000000-0000-4000-8000-000000000412')$$,
  'an owner from another group sees no contribution');
CREATE TEMP TABLE unblocked_epoch AS
SELECT access_epoch FROM app_data.groups WHERE name = 'Group A';
INSERT INTO app_data.blocks (blocker_id, blocked_id)
VALUES ('00000000-0000-4000-8000-000000000401', '00000000-0000-4000-8000-000000000402');
SELECT ok(
  (SELECT access_epoch FROM app_data.groups WHERE name = 'Group A')
    > (SELECT access_epoch FROM unblocked_epoch),
  'blocking advances the shared group epoch'
);
SET LOCAL request.jwt.claim.sub = '00000000-0000-4000-8000-000000000402';
SET LOCAL request.jwt.claims = '{"sub":"00000000-0000-4000-8000-000000000402","role":"authenticated"}';
SELECT is_empty(
  $$SELECT * FROM app_private.group_metric_contributions('00000000-0000-4000-8000-000000000412')$$,
  'an author blocking the viewer hides the contribution');
DELETE FROM app_data.blocks;
INSERT INTO app_data.blocks (blocker_id, blocked_id)
VALUES ('00000000-0000-4000-8000-000000000402', '00000000-0000-4000-8000-000000000401');
SELECT is_empty(
  $$SELECT * FROM app_private.group_metric_contributions('00000000-0000-4000-8000-000000000412')$$,
  'a viewer blocking the author also hides the contribution');
DELETE FROM app_data.blocks;

INSERT INTO app_data.memberships (group_id, user_id)
VALUES ('00000000-0000-4000-8000-000000000420', '00000000-0000-4000-8000-000000000401');
INSERT INTO app_data.participations (tracker_id, group_id, user_id)
VALUES ('00000000-0000-4000-8000-000000000422', '00000000-0000-4000-8000-000000000420', '00000000-0000-4000-8000-000000000401');
SET LOCAL request.jwt.claim.sub = '00000000-0000-4000-8000-000000000403';
SET LOCAL request.jwt.claims = '{"sub":"00000000-0000-4000-8000-000000000403","role":"authenticated"}';
CREATE TEMP TABLE second_mapping AS
SELECT app_private.approve_metric_mapping('00000000-0000-4000-8000-000000000434', 1,
  '00000000-0000-4000-8000-000000000442', 1) AS id;
SET LOCAL request.jwt.claim.sub = '00000000-0000-4000-8000-000000000401';
SET LOCAL request.jwt.claims = '{"sub":"00000000-0000-4000-8000-000000000401","role":"authenticated"}';
SELECT app_private.create_entry_share('00000000-0000-4000-8000-000000000450',
  '00000000-0000-4000-8000-000000000422', m.access_epoch, ARRAY(SELECT id FROM second_mapping))
FROM app_data.memberships m WHERE m.group_id = '00000000-0000-4000-8000-000000000420'
  AND m.user_id = '00000000-0000-4000-8000-000000000401';
SELECT app_private.revoke_entry_share(id) FROM selected_share;
SET LOCAL request.jwt.claim.sub = '00000000-0000-4000-8000-000000000402';
SET LOCAL request.jwt.claims = '{"sub":"00000000-0000-4000-8000-000000000402","role":"authenticated"}';
SELECT is_empty(
  $$SELECT * FROM app_private.group_metric_contributions('00000000-0000-4000-8000-000000000412')$$,
  'revoking a share hides its contribution');
SELECT is((SELECT count(*) FROM app_data.entry_values), 3::bigint,
  'revocation retains all private values');
SET LOCAL request.jwt.claim.sub = '00000000-0000-4000-8000-000000000403';
SET LOCAL request.jwt.claims = '{"sub":"00000000-0000-4000-8000-000000000403","role":"authenticated"}';
SELECT results_eq(
  $$SELECT value_num FROM app_private.group_metric_contributions('00000000-0000-4000-8000-000000000422')$$,
  $$VALUES (4::numeric)$$, 'another group retains only its independently selected value');
UPDATE app_data.participations SET active = false
WHERE tracker_id = '00000000-0000-4000-8000-000000000422';
UPDATE app_data.participations SET active = true
WHERE tracker_id = '00000000-0000-4000-8000-000000000422';
SELECT is_empty(
  $$SELECT * FROM app_private.group_metric_contributions('00000000-0000-4000-8000-000000000422')$$,
  'reactivating participation does not restore an earlier share');
SET LOCAL request.jwt.claim.sub = '00000000-0000-4000-8000-000000000401';
SET LOCAL request.jwt.claims = '{"sub":"00000000-0000-4000-8000-000000000401","role":"authenticated"}';
SELECT app_private.create_entry_share('00000000-0000-4000-8000-000000000450',
  '00000000-0000-4000-8000-000000000422', m.access_epoch, ARRAY(SELECT id FROM second_mapping))
FROM app_data.memberships m WHERE m.group_id = '00000000-0000-4000-8000-000000000420'
  AND m.user_id = '00000000-0000-4000-8000-000000000401';
SET LOCAL request.jwt.claim.sub = '00000000-0000-4000-8000-000000000403';
SET LOCAL request.jwt.claims = '{"sub":"00000000-0000-4000-8000-000000000403","role":"authenticated"}';
UPDATE app_data.trackers SET version = 2 WHERE id = '00000000-0000-4000-8000-000000000411';
INSERT INTO app_data.metric_revisions (tracker_id, metric_id, revision, tracker_version, kind, label, sensitive)
VALUES ('00000000-0000-4000-8000-000000000411', '00000000-0000-4000-8000-000000000434',
        2, 2, 'number', 'Now sensitive', true);
SELECT is_empty(
  $$SELECT * FROM app_private.group_metric_contributions('00000000-0000-4000-8000-000000000422')$$,
  'marking the source metric sensitive removes historical contributions');
SELECT throws_ok(
  $$SELECT app_private.approve_metric_mapping('00000000-0000-4000-8000-000000000434', 1,
    '00000000-0000-4000-8000-000000000442', 1)$$,
  '22023', NULL, 'an older revision cannot evade the current sensitivity');
UPDATE app_data.trackers SET version = 3 WHERE id = '00000000-0000-4000-8000-000000000411';
INSERT INTO app_data.metric_revisions (tracker_id, metric_id, revision, tracker_version, kind, label, sensitive)
VALUES ('00000000-0000-4000-8000-000000000411', '00000000-0000-4000-8000-000000000434',
        3, 3, 'number', 'No longer sensitive', false);
SELECT is_empty(
  $$SELECT * FROM app_private.group_metric_contributions('00000000-0000-4000-8000-000000000422')$$,
  'a subsequent definition change does not reactivate the old share');
SELECT * FROM finish();
ROLLBACK;
