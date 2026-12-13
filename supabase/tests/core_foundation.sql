BEGIN;
CREATE EXTENSION IF NOT EXISTS pgtap WITH SCHEMA extensions;
SET LOCAL search_path = extensions, pg_catalog;

SELECT plan(26);

SELECT has_table('app_data', 'profiles', 'the private profile table exists');
SELECT has_table('app_private', 'app_config', 'the private configuration table exists');
SELECT is(
  (SELECT count(*)::integer FROM pg_class
    WHERE oid IN ('app_data.profiles'::regclass, 'app_private.app_config'::regclass)
      AND relrowsecurity AND relforcerowsecurity),
  2,
  'both tables enforce RLS even for their owners'
);
SELECT ok(NOT has_schema_privilege('anon', 'app_data', 'USAGE'),
  'anonymous sessions cannot access private profile schema');
SELECT ok(NOT has_schema_privilege('authenticated', 'app_data', 'USAGE'),
  'signed-in sessions cannot access private profile schema directly');
SELECT ok(NOT has_schema_privilege('authenticated', 'app_private', 'USAGE'),
  'signed-in sessions cannot access the private config schema');
SELECT ok(NOT has_table_privilege('service_role', 'app_private.app_config', 'UPDATE'),
  'the service JWT does not have blanket access to edit configuration');
SELECT ok(NOT pg_has_role('authenticated', 'tally_data_owner', 'MEMBER'),
  'signed-in sessions cannot assume the data owner role');
SELECT ok(NOT pg_has_role('authenticated', 'tally_profile_writer', 'MEMBER'),
  'signed-in sessions cannot assume the profile writer role');

SET LOCAL ROLE tally_api_owner;
CREATE FUNCTION tally_api.acl_probe() RETURNS integer LANGUAGE SQL AS 'SELECT 1';
RESET ROLE;
SELECT ok(NOT has_function_privilege('anon', 'tally_api.acl_probe()', 'EXECUTE'),
  'new RPCs are denied to anonymous sessions by default');
SELECT ok(NOT has_function_privilege('authenticated', 'tally_api.acl_probe()', 'EXECUTE'),
  'new RPCs are denied to signed-in sessions by default');

INSERT INTO auth.users (id) VALUES
 ('00000000-0000-4000-8000-000000000011'),
 ('00000000-0000-4000-8000-000000000022'),
 ('00000000-0000-4000-8000-000000000033');
INSERT INTO app_data.profiles (id, display_name, tz, locale, week_start, unit_system)
VALUES
 ('00000000-0000-4000-8000-000000000011', 'Test A', 'Europe/Istanbul', 'tr', 1, 'metric'),
 ('00000000-0000-4000-8000-000000000022', 'Test B', 'America/New_York', 'en', 7, 'imperial');

SELECT throws_ok(
  $$UPDATE app_data.profiles SET tz = 'UTC+7' WHERE display_name = 'Test A'$$,
  '23514', NULL, 'profile rejects invalid timezone'
);
SELECT throws_ok(
  $$UPDATE app_data.profiles SET locale = 'de' WHERE display_name = 'Test A'$$,
  '23514', NULL, 'profile rejects unsupported locale'
);
SELECT throws_ok(
  $$UPDATE app_data.profiles SET week_start = 0 WHERE display_name = 'Test A'$$,
  '23514', NULL, 'profile rejects invalid week start'
);
SELECT throws_ok(
  $$UPDATE app_data.profiles SET display_name = repeat(' ', 101) || 'x'
    WHERE display_name = 'Test A'$$,
  '23514', NULL, 'profile limits the complete display name'
);

-- Grant only for this test to prove RLS independently of the production ACL.
GRANT USAGE ON SCHEMA app_data TO authenticated;
GRANT SELECT ON app_data.profiles TO authenticated;
GRANT USAGE ON SCHEMA extensions TO tally_profile_writer;
SET LOCAL ROLE authenticated;
-- Support the claim layouts used by the base image and the initialized stack.
SET LOCAL request.jwt.claim.sub = '00000000-0000-4000-8000-000000000011';
SET LOCAL request.jwt.claims = '{"sub":"00000000-0000-4000-8000-000000000011","role":"authenticated"}';
SELECT results_eq(
  $$SELECT display_name FROM app_data.profiles$$, $$VALUES ('Test A'::text)$$,
  'user A cannot read user B'
);
SET LOCAL request.jwt.claim.sub = '00000000-0000-4000-8000-000000000022';
SET LOCAL request.jwt.claims = '{"sub":"00000000-0000-4000-8000-000000000022","role":"authenticated"}';
SELECT results_eq(
  $$SELECT display_name FROM app_data.profiles$$, $$VALUES ('Test B'::text)$$,
  'user B cannot read user A'
);
RESET ROLE;

SET LOCAL ROLE tally_profile_writer;
UPDATE app_data.profiles SET display_name = 'Changed'
  WHERE id = '00000000-0000-4000-8000-000000000011';
UPDATE app_data.profiles SET display_name = 'Updated B'
  WHERE id = '00000000-0000-4000-8000-000000000022';
SELECT results_eq(
  $$SELECT display_name FROM app_data.profiles$$,
  $$VALUES ('Updated B'::text)$$, 'writer can update the signed-in account'
);
SELECT ok(NOT has_table_privilege(current_user, 'app_data.profiles', 'DELETE'),
  'profile writer has no delete privilege');
SELECT throws_ok(
  $$INSERT INTO app_data.profiles (id, display_name, tz, locale)
    VALUES ('00000000-0000-4000-8000-000000000033', 'Test C', 'UTC', 'en')$$,
  '42501', NULL, 'profile writer cannot create another account profile'
);
RESET ROLE;
SELECT is(
  (SELECT display_name FROM app_data.profiles
    WHERE id = '00000000-0000-4000-8000-000000000011'),
  'Test A', 'writer cannot update another account'
);

DELETE FROM auth.users WHERE id = '00000000-0000-4000-8000-000000000011';
SELECT is((SELECT count(*)::integer FROM app_data.profiles), 1,
  'auth deletion purges the corresponding profile only');
SELECT is(
  (SELECT count(*)::integer FROM app_private.app_config WHERE channel <> 'dev'),
  0, 'local fixtures cannot create staging or production configuration'
);
INSERT INTO app_private.app_config (platform, channel) VALUES ('ios', 'staging');
SELECT is(
  (SELECT count(*)::integer FROM app_private.app_config WHERE channel = 'staging' AND
    NOT sync_enabled AND NOT group_enabled AND NOT group_sharing_write_enabled
    AND NOT group_feed_enabled AND NOT reactions_enabled
    AND NOT push_delivery_enabled AND NOT analytics_collection_enabled
    AND NOT maintenance_mode),
  1, 'all optional behavior defaults off'
);
SELECT throws_ok(
  $$UPDATE app_private.app_config SET max_batch_size = 51$$,
  '23514', NULL, 'push limit cannot exceed the contract'
);
SELECT throws_ok(
  $$UPDATE app_private.app_config SET max_pull_size = 201$$,
  '23514', NULL, 'pull limit cannot exceed the contract'
);

SELECT * FROM finish();
ROLLBACK;
