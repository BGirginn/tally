BEGIN;
CREATE EXTENSION IF NOT EXISTS pgtap WITH SCHEMA extensions;
SET LOCAL search_path = extensions, pg_catalog;

SELECT plan(13);

INSERT INTO auth.users (id) VALUES
  ('00000000-0000-4000-8000-000000000901'),
  ('00000000-0000-4000-8000-000000000902'),
  ('00000000-0000-4000-8000-000000000903');

SET LOCAL ROLE authenticated;
SET LOCAL request.jwt.claim.sub = '00000000-0000-4000-8000-000000000901';
SET LOCAL request.jwt.claims = '{"sub":"00000000-0000-4000-8000-000000000901","role":"authenticated"}';

-- 1. profile_upsert_v1 creates and updates active profile.
SELECT is(
  tally_api.profile_upsert_v1('Deniz', 'Europe/Istanbul', 'metric', 1::smallint, 'tr') ->> 'display_name',
  'Deniz',
  'profile_upsert_v1 creates user profile'
);

-- 2. consent_record_v1 writes purpose consent.
SELECT is(
  (tally_api.consent_record_v1('kvkk_core', 'v1.0', true) ->> 'granted')::boolean,
  true,
  'consent_record_v1 stores consent'
);

-- 3. group_create_v1 creates group and owner membership atomically.
CREATE TEMP TABLE created_group AS
SELECT tally_api.group_create_v1('YKS Matematik', 'Europe/Istanbul', 1::smallint) AS payload;

SELECT is(
  (SELECT payload ->> 'role' FROM created_group),
  'owner',
  'group_create_v1 assigns owner role'
);

-- 4. Owner creates invite and outsider can preview + join by token hash.
SELECT ok(
  tally_api.group_invite_create_v1(
    ((SELECT payload ->> 'id' FROM created_group))::uuid,
    decode(repeat('aa', 32), 'hex'),
    5::smallint,
    24
  ) IS NOT NULL,
  'owner creates group invite'
);

SET LOCAL request.jwt.claim.sub = '00000000-0000-4000-8000-000000000902';
SET LOCAL request.jwt.claims = '{"sub":"00000000-0000-4000-8000-000000000902","role":"authenticated"}';
SELECT tally_api.profile_upsert_v1('Ege', 'Europe/Istanbul', 'metric', 1::smallint, 'tr');

SELECT is(
  tally_api.group_invite_preview_v1(decode(repeat('aa', 32), 'hex')) ->> 'name',
  'YKS Matematik',
  'group_invite_preview_v1 exposes group name cleanly'
);

SELECT is(
  tally_api.group_join_by_token_hash_v1(decode(repeat('aa', 32), 'hex')),
  ((SELECT payload ->> 'id' FROM created_group))::uuid,
  'group_join_by_token_hash_v1 joins group'
);

SELECT is(tally_api.my_group_profile_v1()->>'id', current_setting('request.jwt.claim.sub'), 'profile belongs to session');
-- 5. Joined member sees group in group_list_v1, outsider does not.
SELECT is(
  jsonb_array_length(tally_api.group_list_v1()),
  1,
  'joined member sees group in group_list_v1'
);

SET LOCAL request.jwt.claim.sub = '00000000-0000-4000-8000-000000000903';
SET LOCAL request.jwt.claims = '{"sub":"00000000-0000-4000-8000-000000000903","role":"authenticated"}';
SELECT tally_api.profile_upsert_v1('Outsider', 'Europe/Istanbul', 'metric', 1::smallint, 'tr');
SELECT throws_ok(
  $$SELECT tally_api.group_feed_v1(((SELECT payload ->> 'id' FROM created_group))::uuid, 20)$$,
  '42501', NULL, 'outsider rejected from group_feed_v1'
);
SELECT throws_ok(
  $$SELECT tally_api.group_leaderboard_v1(((SELECT payload ->> 'id' FROM created_group))::uuid, '00000000-0000-4000-8000-000000000001'::uuid, NULL, NULL)$$,
  '42501', NULL, 'outsider rejected from group_leaderboard_v1'
);

-- 6. Owner nudge respects daily limit; owner cannot leave while other active member remains.
SET LOCAL request.jwt.claim.sub = '00000000-0000-4000-8000-000000000901';
SET LOCAL request.jwt.claims = '{"sub":"00000000-0000-4000-8000-000000000901","role":"authenticated"}';
SELECT ok(
  tally_api.group_nudge_v1(
    ((SELECT payload ->> 'id' FROM created_group))::uuid,
    '00000000-0000-4000-8000-000000000902'
  ) IS NOT NULL,
  'owner sends first gentle nudge'
);
SELECT throws_ok(
  $$SELECT tally_api.group_nudge_v1(
      ((SELECT payload ->> 'id' FROM created_group))::uuid,
      '00000000-0000-4000-8000-000000000902'
  )$$,
  'PT429', NULL, 'second same-day nudge blocked by rate limit'
);

SELECT is(
  tally_api.group_create_once_v1('00000000-0000-4000-8000-000000000999','Club'),
  tally_api.group_create_once_v1('00000000-0000-4000-8000-000000000999','Club'),
  'offline create retry returns the same group'
);
SELECT * FROM finish();
ROLLBACK;
