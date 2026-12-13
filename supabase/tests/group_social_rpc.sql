BEGIN;
CREATE EXTENSION IF NOT EXISTS pgtap WITH SCHEMA extensions;
SET LOCAL search_path = extensions, pg_catalog;

SELECT plan(10);

SELECT has_table('app_data', 'feed_events', 'feed_events table exists');
SELECT has_table('app_data', 'feed_reactions', 'feed_reactions table exists');
SELECT has_table('app_data', 'feed_cheers', 'feed_cheers table exists');
SELECT has_table('app_data', 'group_challenges', 'group_challenges table exists');

INSERT INTO auth.users (id) VALUES
  ('00000000-0000-4000-8000-000000000601'),
  ('00000000-0000-4000-8000-000000000602'),
  ('00000000-0000-4000-8000-000000000603');
INSERT INTO app_data.profiles (id, display_name, tz, locale)
SELECT id, 'Social fixture', 'UTC', 'en' FROM auth.users
WHERE id IN (
  '00000000-0000-4000-8000-000000000601',
  '00000000-0000-4000-8000-000000000602',
  '00000000-0000-4000-8000-000000000603'
);
INSERT INTO app_data.groups (id, owner_user_id, name, tz)
VALUES ('00000000-0000-4000-8000-000000000610', '00000000-0000-4000-8000-000000000601', 'Alpha Club', 'UTC');
INSERT INTO app_data.memberships (group_id, user_id, role) VALUES
  ('00000000-0000-4000-8000-000000000610', '00000000-0000-4000-8000-000000000601', 'owner'),
  ('00000000-0000-4000-8000-000000000610', '00000000-0000-4000-8000-000000000602', 'member');
INSERT INTO app_data.trackers (id, scope, group_id, name, privacy_class)
VALUES ('00000000-0000-4000-8000-000000000620', 'group', '00000000-0000-4000-8000-000000000610', 'Reading', 'normal');
INSERT INTO app_data.feed_events (id, group_id, actor_id, event_type, payload_projection)
VALUES ('00000000-0000-4000-8000-000000000630', '00000000-0000-4000-8000-000000000610', '00000000-0000-4000-8000-000000000602', 'entry_shared', '{"amount":42}'::jsonb);
SET CONSTRAINTS ALL IMMEDIATE;

-- Grant schema usage only inside this rolled-back test transaction to assert RLS.
GRANT USAGE ON SCHEMA app_data TO authenticated;
GRANT SELECT ON app_data.profiles, app_data.memberships, app_data.blocks TO authenticated;

-- Owner reacts & cheers on member's feed event and creates a challenge.
SET LOCAL ROLE authenticated;
SET LOCAL request.jwt.claim.sub = '00000000-0000-4000-8000-000000000601';
SET LOCAL request.jwt.claims = '{"sub":"00000000-0000-4000-8000-000000000601","role":"authenticated"}';

SELECT is(tally_api.group_toggle_reaction_v1('00000000-0000-4000-8000-000000000630', '🔥'), true, 'reaction added');
SELECT throws_ok(
  $$SELECT tally_api.group_toggle_reaction_v1('00000000-0000-4000-8000-000000000630', '💩')$$,
  '22023', NULL, 'rejects disallowed emoji');
SELECT throws_ok(
  $$SELECT tally_api.group_send_cheer_v1('00000000-0000-4000-8000-000000000630', 'free_text_hi')$$,
  '22023', NULL, 'rejects free text or unknown cheer key');

CREATE TEMP TABLE created_ch AS
SELECT tally_api.group_create_challenge_v1(
  '00000000-0000-4000-8000-000000000610',
  '00000000-0000-4000-8000-000000000620',
  'Weekly 100 Pages',
  100,
  now() - interval '1 day',
  now() + interval '6 days',
  false,
  false
) AS id;
SELECT is((SELECT count(*) FROM app_data.group_challenges WHERE id = (SELECT id FROM created_ch)), 1::bigint, 'challenge visible to member');

-- Blocking member hides their feed events from blocker RLS read.
SELECT tally_api.group_block_member_v1('00000000-0000-4000-8000-000000000602', true);
SELECT is((SELECT count(*) FROM app_data.feed_events), 0::bigint, 'blocked actor feed event hidden under RLS');

-- Non-member cannot read group challenges under RLS.
SET LOCAL request.jwt.claim.sub = '00000000-0000-4000-8000-000000000603';
SET LOCAL request.jwt.claims = '{"sub":"00000000-0000-4000-8000-000000000603","role":"authenticated"}';
SELECT is((SELECT count(*) FROM app_data.group_challenges), 0::bigint, 'non-member sees 0 group challenges');

SELECT * FROM finish();
ROLLBACK;
