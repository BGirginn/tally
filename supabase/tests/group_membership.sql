BEGIN;
CREATE EXTENSION IF NOT EXISTS pgtap WITH SCHEMA extensions;
SET LOCAL search_path = extensions, pg_catalog;

SELECT plan(29);
SELECT has_table('app_data', 'groups', 'private groups exist');
SELECT has_table('app_data', 'memberships', 'private memberships exist');
SELECT has_table('app_private', 'invites', 'invites are in the private schema');
SELECT ok(NOT has_table_privilege('authenticated', 'app_data.groups', 'SELECT'),
  'signed-in clients have no direct read grant for group rows');

INSERT INTO auth.users (id)
VALUES ('00000000-0000-4000-8000-000000000301'), ('00000000-0000-4000-8000-000000000302'),
       ('00000000-0000-4000-8000-000000000303'), ('00000000-0000-4000-8000-000000000304');
INSERT INTO app_data.profiles (id, display_name, tz, locale)
SELECT id, 'Member fixture', 'UTC', 'en'
FROM auth.users WHERE id IN ('00000000-0000-4000-8000-000000000301', '00000000-0000-4000-8000-000000000302',
                             '00000000-0000-4000-8000-000000000303', '00000000-0000-4000-8000-000000000304');
INSERT INTO app_data.groups (id, owner_user_id, name, tz)
VALUES ('00000000-0000-4000-8000-000000000310', '00000000-0000-4000-8000-000000000301', 'Group A', 'UTC'),
       ('00000000-0000-4000-8000-000000000320', '00000000-0000-4000-8000-000000000303', 'Group B', 'UTC');
INSERT INTO app_data.memberships (group_id, user_id, role)
VALUES ('00000000-0000-4000-8000-000000000310', '00000000-0000-4000-8000-000000000301', 'owner'),
       ('00000000-0000-4000-8000-000000000320', '00000000-0000-4000-8000-000000000303', 'owner');
SET CONSTRAINTS ALL IMMEDIATE;
SET CONSTRAINTS ALL DEFERRED;

SELECT throws_ok(
  $$INSERT INTO app_data.memberships (group_id, user_id, role)
    VALUES ('00000000-0000-4000-8000-000000000310', '00000000-0000-4000-8000-000000000302', 'owner')$$,
  '23505', NULL, 'a group cannot have a second active owner'
);
SELECT throws_ok(
  $test$DO $inner$ BEGIN
    UPDATE app_data.memberships SET status = 'left'
    WHERE user_id = '00000000-0000-4000-8000-000000000301';
    SET CONSTRAINTS ALL IMMEDIATE;
  END $inner$$test$,
  '23503', NULL, 'an owner cannot leave without transferring ownership'
);
SELECT throws_ok(
  $$INSERT INTO app_data.trackers (scope, group_id, name)
    VALUES ('group', '00000000-0000-4000-8000-000000000399', 'Missing group')$$,
  '23503', NULL, 'the group tracker must belong to an existing group'
);
INSERT INTO app_data.trackers (id, scope, group_id, name)
VALUES ('00000000-0000-4000-8000-000000000311', 'group', '00000000-0000-4000-8000-000000000310', 'Reading'),
       ('00000000-0000-4000-8000-000000000321', 'group', '00000000-0000-4000-8000-000000000320', 'Running');
INSERT INTO app_private.invites (group_id, token_hash, expires_at, max_uses)
VALUES ('00000000-0000-4000-8000-000000000310', decode(repeat('ab', 32), 'hex'), now() + interval '1 hour', 1);
SELECT ok(
  NOT has_function_privilege('authenticated', 'app_private.redeem_group_invite(bytea)', 'EXECUTE'),
  'client roles cannot execute the internal invite function'
);
SET LOCAL request.jwt.claim.sub = '00000000-0000-4000-8000-000000000302';
SET LOCAL request.jwt.claims = '{"sub":"00000000-0000-4000-8000-000000000302","role":"authenticated"}';
SELECT is(
  app_private.redeem_group_invite(decode(repeat('ab', 32), 'hex')),
  '00000000-0000-4000-8000-000000000310'::uuid,
  'the principal joins with a valid invite'
);
SELECT is(
  app_private.redeem_group_invite(decode(repeat('ab', 32), 'hex')),
  '00000000-0000-4000-8000-000000000310'::uuid,
  'a retry for an active member is idempotent'
);
SELECT is((SELECT uses FROM app_private.invites)::integer, 1,
  'retry consumes no extra use');
SET LOCAL request.jwt.claim.sub = '00000000-0000-4000-8000-000000000304';
SET LOCAL request.jwt.claims = '{"sub":"00000000-0000-4000-8000-000000000304","role":"authenticated"}';
SELECT throws_ok(
  $$SELECT app_private.redeem_group_invite(decode(repeat('ab', 32), 'hex'))$$,
  '22023', NULL, 'the invite rejects a different principal after capacity is reached'
);

SET LOCAL request.jwt.claim.sub = '00000000-0000-4000-8000-000000000302';
SET LOCAL request.jwt.claims = '{"sub":"00000000-0000-4000-8000-000000000302","role":"authenticated"}';
GRANT USAGE ON SCHEMA app_data TO authenticated;
GRANT SELECT ON app_data.groups, app_data.memberships, app_data.trackers TO authenticated;
GRANT SELECT (id, deleted_at) ON app_data.profiles TO authenticated;
SET LOCAL ROLE authenticated;
SELECT results_eq('SELECT name FROM app_data.groups', $$VALUES ('Group A'::text)$$,
  'a member cannot see the other group');
SELECT results_eq('SELECT name FROM app_data.trackers', $$VALUES ('Reading'::text)$$,
  'a member cannot see trackers in the other group');
RESET ROLE;
SELECT throws_ok(
  $$INSERT INTO app_data.participations (tracker_id, group_id, user_id)
    VALUES ('00000000-0000-4000-8000-000000000321', '00000000-0000-4000-8000-000000000310',
      '00000000-0000-4000-8000-000000000302')$$,
  '23503', NULL, 'participation cannot link a tracker to a different group'
);
INSERT INTO app_data.participations (tracker_id, group_id, user_id)
VALUES ('00000000-0000-4000-8000-000000000311', '00000000-0000-4000-8000-000000000310',
        '00000000-0000-4000-8000-000000000302');
CREATE TEMP TABLE prior_epoch AS
SELECT access_epoch FROM app_data.memberships WHERE user_id = '00000000-0000-4000-8000-000000000302';
CREATE TEMP TABLE prior_join_epoch AS
SELECT join_epoch FROM app_data.memberships WHERE user_id = '00000000-0000-4000-8000-000000000302';
CREATE TEMP TABLE prior_group_epoch AS
SELECT access_epoch FROM app_data.groups WHERE name = 'Group A';
UPDATE app_data.participations SET leaderboard_opt_in = true;
SELECT ok(
  (SELECT access_epoch FROM app_data.groups WHERE name = 'Group A')
    > (SELECT access_epoch FROM prior_group_epoch),
  'a participation visibility change advances the group epoch'
);
UPDATE app_data.memberships SET status = 'left' WHERE user_id = '00000000-0000-4000-8000-000000000302';
SELECT ok(
  (SELECT access_epoch FROM app_data.memberships WHERE user_id = '00000000-0000-4000-8000-000000000302')
    > (SELECT access_epoch FROM prior_epoch), 'leaving advances the membership epoch'
);
SELECT is((SELECT active FROM app_data.participations), false,
  'leaving disables existing participations');
SET LOCAL ROLE authenticated;
SELECT is_empty('SELECT name FROM app_data.groups', 'a former member loses group visibility');
RESET ROLE;

INSERT INTO app_private.invites (group_id, token_hash, expires_at, max_uses)
VALUES ('00000000-0000-4000-8000-000000000310', decode(repeat('cd', 32), 'hex'), now() + interval '1 hour', 1);
SELECT is(app_private.redeem_group_invite(decode(repeat('cd', 32), 'hex')),
  '00000000-0000-4000-8000-000000000310'::uuid, 'a departed member can rejoin with a new invite');
SELECT is((SELECT active FROM app_data.participations), false,
  'rejoining does not restore prior participation');
SELECT ok(
  (SELECT join_epoch FROM app_data.memberships WHERE user_id = '00000000-0000-4000-8000-000000000302')
    > (SELECT join_epoch FROM prior_join_epoch),
  'rejoining creates a new membership generation'
);
SELECT throws_ok(
  $$SELECT app_private.transfer_group_owner('00000000-0000-4000-8000-000000000310',
    '00000000-0000-4000-8000-000000000302')$$,
  '42501', NULL, 'a member cannot initiate ownership transfer'
);
SET LOCAL request.jwt.claim.sub = '00000000-0000-4000-8000-000000000301';
SET LOCAL request.jwt.claims = '{"sub":"00000000-0000-4000-8000-000000000301","role":"authenticated"}';
SELECT throws_ok(
  $$SELECT app_private.transfer_group_owner('00000000-0000-4000-8000-000000000310',
    '00000000-0000-4000-8000-000000000303')$$,
  '22023', NULL, 'the recipient must already be active in the same group'
);
CREATE TEMP TABLE before_transfer AS
SELECT join_epoch FROM app_data.memberships WHERE user_id = '00000000-0000-4000-8000-000000000302';
SELECT app_private.transfer_group_owner('00000000-0000-4000-8000-000000000310',
  '00000000-0000-4000-8000-000000000302');
SET CONSTRAINTS ALL IMMEDIATE;
SELECT is(
  (SELECT owner_user_id FROM app_data.groups WHERE name = 'Group A'),
  '00000000-0000-4000-8000-000000000302'::uuid, 'transfer updates the group owner'
);
SELECT is(
  (SELECT role::text FROM app_data.memberships WHERE user_id = '00000000-0000-4000-8000-000000000301'),
  'member', 'the previous owner retains ordinary membership'
);
SELECT is(
  (SELECT join_epoch FROM app_data.memberships WHERE user_id = '00000000-0000-4000-8000-000000000302'),
  (SELECT join_epoch FROM before_transfer),
  'role changes preserve the active membership generation'
);
UPDATE app_data.profiles SET deleted_at = now()
  WHERE id = '00000000-0000-4000-8000-000000000302';
SET LOCAL request.jwt.claim.sub = '00000000-0000-4000-8000-000000000302';
SET LOCAL request.jwt.claims = '{"sub":"00000000-0000-4000-8000-000000000302","role":"authenticated"}';
SET LOCAL ROLE authenticated;
SELECT is_empty('SELECT name FROM app_data.groups',
  'a profile pending deletion loses group visibility');
RESET ROLE;
SELECT throws_ok('UPDATE app_data.participations SET active = true',
  '23514', NULL, 'a profile pending deletion cannot reactivate participation');
SELECT * FROM finish();
ROLLBACK;
