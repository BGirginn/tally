BEGIN;
CREATE EXTENSION IF NOT EXISTS pgtap WITH SCHEMA extensions;
SET LOCAL search_path = extensions, pg_catalog;

SELECT plan(10);
SELECT has_table('app_private', 'reports', 'reports stay in a private schema');
SELECT ok(NOT has_table_privilege('authenticated', 'app_private.reports', 'SELECT'),
  'signed-in clients cannot read report rows');

INSERT INTO auth.users (id)
VALUES ('00000000-0000-4000-8000-000000000501'), ('00000000-0000-4000-8000-000000000502'),
       ('00000000-0000-4000-8000-000000000503');
INSERT INTO app_data.profiles (id, display_name, tz, locale)
SELECT id, 'Report fixture', 'UTC', 'en'
FROM auth.users WHERE id IN ('00000000-0000-4000-8000-000000000501',
  '00000000-0000-4000-8000-000000000502', '00000000-0000-4000-8000-000000000503');
INSERT INTO app_data.groups (id, owner_user_id, name, tz)
VALUES ('00000000-0000-4000-8000-000000000510', '00000000-0000-4000-8000-000000000501', 'Group A', 'UTC'),
       ('00000000-0000-4000-8000-000000000520', '00000000-0000-4000-8000-000000000503', 'Group B', 'UTC');
INSERT INTO app_data.memberships (group_id, user_id, role)
VALUES ('00000000-0000-4000-8000-000000000510', '00000000-0000-4000-8000-000000000501', 'owner'),
       ('00000000-0000-4000-8000-000000000510', '00000000-0000-4000-8000-000000000502', 'member'),
       ('00000000-0000-4000-8000-000000000520', '00000000-0000-4000-8000-000000000503', 'owner');
SET CONSTRAINTS ALL IMMEDIATE;

SET LOCAL request.jwt.claim.sub = '00000000-0000-4000-8000-000000000501';
SET LOCAL request.jwt.claims = '{"sub":"00000000-0000-4000-8000-000000000501","role":"authenticated"}';
SELECT throws_ok(
  $$SELECT app_private.set_user_block('00000000-0000-4000-8000-000000000503', true)$$,
  '42501', NULL, 'cannot block an unknown account outside the shared group');
SELECT app_private.set_user_block('00000000-0000-4000-8000-000000000502', true);
SELECT app_private.set_user_block('00000000-0000-4000-8000-000000000502', true);
SELECT is((SELECT count(*) FROM app_data.blocks WHERE blocker_id = '00000000-0000-4000-8000-000000000501'),
  1::bigint, 'repeat blocking creates a single directed block');

CREATE TEMP TABLE first_report AS
SELECT app_private.submit_report('user', '00000000-0000-4000-8000-000000000502',
 'harassment', '00000000-0000-4000-8000-000000000540') AS id;
SELECT is(
  app_private.submit_report('user', '00000000-0000-4000-8000-000000000502',
    'harassment', '00000000-0000-4000-8000-000000000540'),
  (SELECT id FROM first_report), 'reporting a blocked peer is allowed and retries reuse the case');
SELECT throws_ok(
  $$SELECT app_private.submit_report('user', '00000000-0000-4000-8000-000000000502',
    'spam', '00000000-0000-4000-8000-000000000540')$$,
  '23505', NULL, 'the same request id cannot modify a submitted report');
SELECT throws_ok(
  $$SELECT app_private.submit_report('group', '00000000-0000-4000-8000-000000000520',
    'spam', '00000000-0000-4000-8000-000000000541')$$,
  '42501', NULL, 'a reporter cannot submit against another private group');
SELECT is((SELECT status::text FROM app_private.reports WHERE id = (SELECT id FROM first_report)),
  'received', 'reports enter the moderation queue');

UPDATE app_data.memberships SET status = 'left'
WHERE user_id = '00000000-0000-4000-8000-000000000502';
SELECT app_private.set_user_block('00000000-0000-4000-8000-000000000502', false);
SELECT is((SELECT count(*) FROM app_data.blocks WHERE blocker_id = '00000000-0000-4000-8000-000000000501'),
  0::bigint, 'a client can unblock after the peer leaves the group');
SELECT is((SELECT count(*) FROM app_private.reports WHERE id = (SELECT id FROM first_report)),
  1::bigint, 'unblocking leaves the submitted moderation case intact');

SELECT * FROM finish();
ROLLBACK;
