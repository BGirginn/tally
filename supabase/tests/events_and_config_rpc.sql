BEGIN;
CREATE EXTENSION IF NOT EXISTS pgtap WITH SCHEMA extensions;
SET LOCAL search_path = extensions, pg_catalog;

SELECT plan(7);

INSERT INTO auth.users (id) VALUES
  ('00000000-0000-4000-8000-000000000901'),
  ('00000000-0000-4000-8000-000000000902'),
  ('00000000-0000-4000-8000-000000000903');
INSERT INTO app_data.profiles (id, display_name, tz, locale)
SELECT id, 'Event fixture', 'UTC', 'en' FROM auth.users
WHERE id IN (
  '00000000-0000-4000-8000-000000000901',
  '00000000-0000-4000-8000-000000000902',
  '00000000-0000-4000-8000-000000000903'
);
INSERT INTO app_data.groups (id, owner_user_id, name, tz)
VALUES ('00000000-0000-4000-8000-000000000910', '00000000-0000-4000-8000-000000000901', 'Evening Study', 'UTC');
INSERT INTO app_data.memberships (group_id, user_id, role) VALUES
  ('00000000-0000-4000-8000-000000000910', '00000000-0000-4000-8000-000000000901', 'owner'),
  ('00000000-0000-4000-8000-000000000910', '00000000-0000-4000-8000-000000000902', 'member');
SET CONSTRAINTS ALL IMMEDIATE;

-- Grant schema usage only inside this rolled-back test transaction to assert RLS.
GRANT USAGE ON SCHEMA app_data TO authenticated;
GRANT SELECT ON app_data.profiles, app_data.memberships TO authenticated;

SET LOCAL ROLE authenticated;
SET LOCAL request.jwt.claim.sub = '00000000-0000-4000-8000-000000000901';
SET LOCAL request.jwt.claims = '{"sub":"00000000-0000-4000-8000-000000000901","role":"authenticated"}';

-- 1. Owner creates an event.
CREATE TEMP TABLE ev_ref AS
SELECT tally_api.group_create_event_v1(
  '00000000-0000-4000-8000-000000000910',
  'Silent Pomodoro Hour',
  'Bring your own book',
  now() + interval '1 day',
  now() + interval '1 day 1 hour'
) AS id;
SELECT is((SELECT count(*) FROM app_data.group_events WHERE id = (SELECT id FROM ev_ref)), 1::bigint, 'group event created');

-- 2. Member RSVPs twice idempotently -> 1 row, then removes RSVP.
SET LOCAL request.jwt.claim.sub = '00000000-0000-4000-8000-000000000902';
SET LOCAL request.jwt.claims = '{"sub":"00000000-0000-4000-8000-000000000902","role":"authenticated"}';
SELECT tally_api.group_set_rsvp_v1((SELECT id FROM ev_ref), true);
SELECT tally_api.group_set_rsvp_v1((SELECT id FROM ev_ref), true);
SELECT is((SELECT count(*) FROM app_data.event_rsvps WHERE event_id = (SELECT id FROM ev_ref)), 1::bigint, 'RSVP is idempotent');
SELECT is(tally_api.group_set_rsvp_v1((SELECT id FROM ev_ref), false), false, 'RSVP removed cleanly');

-- 3. Regular member cannot create event.
SELECT throws_ok(
  $$SELECT tally_api.group_create_event_v1('00000000-0000-4000-8000-000000000910', 'Unauthorized', '', now() + interval '1 day', now() + interval '2 days')$$,
  '42501', NULL, 'non-admin member cannot create group event'
);

-- 4. Owner cancels event; further RSVP attending=true rejected.
SET LOCAL request.jwt.claim.sub = '00000000-0000-4000-8000-000000000901';
SET LOCAL request.jwt.claims = '{"sub":"00000000-0000-4000-8000-000000000901","role":"authenticated"}';
SELECT tally_api.group_cancel_event_v1((SELECT id FROM ev_ref));
SELECT throws_ok(
  $$SELECT tally_api.group_set_rsvp_v1((SELECT id FROM ev_ref), true)$$,
  '22023', NULL, 'cancelled event rejects new RSVP'
);

-- 5. Non-member sees 0 events under RLS, and app_config_get_v1 returns v1 payload.
SET LOCAL request.jwt.claim.sub = '00000000-0000-4000-8000-000000000903';
SET LOCAL request.jwt.claims = '{"sub":"00000000-0000-4000-8000-000000000903","role":"authenticated"}';
SELECT is((SELECT count(*) FROM app_data.group_events), 0::bigint, 'non-member cannot read group events');
SELECT is(tally_api.app_config_get_v1('ios', 'prod') ->> 'api_version', 'v1', 'app_config_get_v1 returns valid v1 JSON');

SELECT * FROM finish();
ROLLBACK;
