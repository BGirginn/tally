BEGIN;
CREATE EXTENSION IF NOT EXISTS pgtap WITH SCHEMA extensions;
SET LOCAL search_path = extensions, pg_catalog;

SELECT plan(7);

SELECT is(
  (SELECT count(*) FROM app_data.tracker_templates WHERE revision = 1),
  8::bigint,
  'all 8 MVP tracker templates are seeded at revision 1'
);

INSERT INTO auth.users (id) VALUES
  ('00000000-0000-4000-8000-000000000701'),
  ('00000000-0000-4000-8000-000000000702');
INSERT INTO app_data.profiles (id, display_name, tz, locale)
SELECT id, 'Push fixture', 'UTC', 'en' FROM auth.users
WHERE id IN ('00000000-0000-4000-8000-000000000701', '00000000-0000-4000-8000-000000000702');
INSERT INTO app_data.groups (id, owner_user_id, name, tz)
VALUES ('00000000-0000-4000-8000-000000000710', '00000000-0000-4000-8000-000000000701', 'Transfer Group', 'UTC');
INSERT INTO app_data.memberships (group_id, user_id, role) VALUES
  ('00000000-0000-4000-8000-000000000710', '00000000-0000-4000-8000-000000000701', 'owner'),
  ('00000000-0000-4000-8000-000000000710', '00000000-0000-4000-8000-000000000702', 'member');
SET CONSTRAINTS ALL IMMEDIATE;
SET CONSTRAINTS ALL DEFERRED;

-- Grant schema usage and read privilege inside this rolled-back test transaction.
GRANT USAGE ON SCHEMA app_data TO authenticated;
GRANT SELECT ON app_data.groups, app_data.memberships, app_data.profiles TO authenticated;

SET LOCAL ROLE authenticated;
SET LOCAL request.jwt.claim.sub = '00000000-0000-4000-8000-000000000701';
SET LOCAL request.jwt.claims = '{"sub":"00000000-0000-4000-8000-000000000701","role":"authenticated"}';

SELECT tally_api.push_register_token_v1(
  '00000000-0000-4000-8000-000000000790',
  'ios',
  decode(repeat('ab', 32), 'hex')
);
SELECT tally_api.notification_preferences_upsert_v1(false, true, true, 23::smallint, 7::smallint);
SELECT is((SELECT count(*) FROM app_data.push_tokens WHERE revoked_at IS NULL), 1::bigint, 'token registered');
SELECT tally_api.push_revoke_device_tokens_v1('00000000-0000-4000-8000-000000000790');
SELECT is((SELECT count(*) FROM app_data.push_tokens WHERE revoked_at IS NOT NULL), 1::bigint, 'token revoked');

-- Owner promotes member to admin, then transfers ownership.
SELECT tally_api.group_update_member_role_v1(
  '00000000-0000-4000-8000-000000000710',
  '00000000-0000-4000-8000-000000000702',
  'admin'
);
SELECT tally_api.group_transfer_ownership_v1(
  '00000000-0000-4000-8000-000000000710',
  '00000000-0000-4000-8000-000000000702'
);
SELECT is(
  (SELECT owner_user_id FROM app_data.groups WHERE id = '00000000-0000-4000-8000-000000000710'),
  '00000000-0000-4000-8000-000000000702'::uuid,
  'ownership transferred cleanly'
);

-- Second user cannot read first user push tokens or notification prefs under RLS, and former owner cannot demote new owner.
SET LOCAL request.jwt.claim.sub = '00000000-0000-4000-8000-000000000702';
SET LOCAL request.jwt.claims = '{"sub":"00000000-0000-4000-8000-000000000702","role":"authenticated"}';
SELECT is((SELECT count(*) FROM app_data.push_tokens), 0::bigint, 'push tokens isolated per user');
SELECT is((SELECT count(*) FROM app_data.notification_preferences), 0::bigint, 'notification preferences isolated per user');
SELECT throws_ok(
  $$SELECT tally_api.group_update_member_role_v1(
    '00000000-0000-4000-8000-000000000710',
    '00000000-0000-4000-8000-000000000701',
    'owner'
  )$$,
  '22023', NULL, 'rejects direct owner assignment via role update'
);

SELECT * FROM finish();
ROLLBACK;
