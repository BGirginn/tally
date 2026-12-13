BEGIN;
CREATE EXTENSION IF NOT EXISTS pgtap WITH SCHEMA extensions;
SET LOCAL search_path = extensions, pg_catalog;
SELECT plan(20);

CREATE FUNCTION pg_temp.uid(n integer) RETURNS uuid LANGUAGE sql IMMUTABLE AS $$
  SELECT ('00000000-0000-4000-8000-' || lpad((800 + n)::text, 12, '0'))::uuid;
$$;

CREATE FUNCTION pg_temp.sign_in(n integer) RETURNS void LANGUAGE plpgsql AS $$
BEGIN
  PERFORM set_config('request.jwt.claim.sub', pg_temp.uid(n)::text, true);
  PERFORM set_config('request.jwt.claims',
    jsonb_build_object('sub', pg_temp.uid(n), 'role', 'authenticated')::text, true);
END;
$$;

INSERT INTO auth.users (id) SELECT pg_temp.uid(n) FROM generate_series(1, 2) n;
INSERT INTO app_data.profiles (id, display_name, tz, locale)
SELECT pg_temp.uid(n), 'Sync fixture', 'UTC', 'en' FROM generate_series(1, 2) n;
SELECT pg_temp.sign_in(1);

SELECT throws_ok($$SELECT app_private.sync_mutation_receipt(pg_temp.uid(10), pg_temp.uid(20), '{}')$$,
  '42501', NULL, 'unknown device cannot start sync');
SELECT app_private.register_sync_device(pg_temp.uid(10));
SELECT app_private.register_sync_device(pg_temp.uid(11));
SELECT app_private.register_sync_device(pg_temp.uid(10));
SELECT is((SELECT count(*) FROM app_private.devices), 2::bigint, 'registering the same device is idempotent');
SELECT is(app_private.sync_mutation_receipt(pg_temp.uid(10), pg_temp.uid(20), '{"a":[1],"b":"0.20"}'),
  NULL::jsonb, 'unused mutation has no receipt');

SELECT app_private.record_sync_receipt(pg_temp.uid(10), pg_temp.uid(20), '{"a":[1],"b":"0.20"}',
  'applied', pg_temp.uid(30), 1, NULL);
SELECT is(app_private.sync_mutation_receipt(pg_temp.uid(11), pg_temp.uid(20), '{"b":"0.20","a":[1.0]}')->>'revision',
  '1', 'same canonical JSON returns the original receipt from another authorized device');
SELECT is(app_private.sync_mutation_receipt(pg_temp.uid(11), pg_temp.uid(20), '{"a":[1],"b":"0.21"}')->>'code',
  'idempotency_mismatch', 'a changed amount cannot reuse the same mutation ID');
SELECT throws_ok($$SELECT app_private.record_sync_receipt(pg_temp.uid(10), pg_temp.uid(21), '{}',
  'deferred', pg_temp.uid(30), NULL, 'dependency_pending')$$, '22P02', NULL,
  'a temporary result cannot become a terminal receipt');

SAVEPOINT cancelled;
SELECT app_private.append_sync_entity_change('entry', pg_temp.uid(30), 'upsert', 1);
SELECT app_private.record_sync_receipt(pg_temp.uid(10), pg_temp.uid(21), '{}', 'applied', pg_temp.uid(30), 1, NULL);
ROLLBACK TO cancelled;
SELECT is(app_private.sync_mutation_receipt(pg_temp.uid(10), pg_temp.uid(21), '{}'), NULL::jsonb,
  'a rolled-back change leaves no receipt');
SELECT is(app_private.append_sync_entity_change('entry', pg_temp.uid(30), 'upsert', 1), 1::bigint,
  'a rolled-back allocation did not leave a sequence gap');
SELECT is(app_private.append_sync_entity_change('entry', pg_temp.uid(30), 'delete', 2), 2::bigint,
  'tombstone advances the sequence');
SELECT results_eq(
  $$SELECT (page->>'next_seq')::bigint, (page->>'high_seq')::bigint, jsonb_array_length(page->'changes')
    FROM (SELECT app_private.read_sync_change_page(pg_temp.uid(10), 0, 1) page) data$$,
  $$VALUES (1::bigint, 2::bigint, 1)$$, 'pull scans one change at a time and keeps the watermark');
SELECT is(
  app_private.read_sync_change_page(pg_temp.uid(10), 1, 2)->'changes'->0->>'kind', 'delete',
  'next page contains the tombstone');
SELECT throws_ok(
  $$SELECT app_private.read_sync_change_page(pg_temp.uid(10), 3, 2)$$, '22023', NULL,
  'an unissued future cursor cannot skip changes');

UPDATE app_private.sync_heads SET retention_floor = 1 WHERE user_id = pg_temp.uid(1);
SELECT throws_ok(
  $$SELECT app_private.read_sync_change_page(pg_temp.uid(10), 0, 2)$$, 'PT410', NULL,
  'expired cursors require a snapshot before continuing');

SELECT pg_temp.sign_in(2);
SELECT throws_ok(
  $$SELECT app_private.read_sync_change_page(pg_temp.uid(10), 0, 2)$$, '42501', NULL,
  'a device registered to another account cannot read');
SELECT app_private.register_sync_device(pg_temp.uid(12));
SELECT is(
  app_private.read_sync_change_page(pg_temp.uid(12), 0, 2)->>'high_seq', '0',
  'a new account has no movements from another account');
SELECT is(
  app_private.sync_mutation_receipt(pg_temp.uid(12), pg_temp.uid(20), '{"a":[1],"b":"0.20"}'),
  NULL::jsonb, 'same mutation ID in different accounts does not share receipts');

SELECT pg_temp.sign_in(1);
SELECT app_private.revoke_sync_device(pg_temp.uid(10));
SELECT throws_ok(
  $$SELECT app_private.sync_mutation_receipt(pg_temp.uid(10), pg_temp.uid(20), '{"a":[1],"b":"0.20"}')$$,
  '42501', NULL, 'revoked device cannot replay even a valid receipt');
SELECT throws_ok(
  $$SELECT app_private.register_sync_device(pg_temp.uid(10))$$,
  '42501', NULL, 'registration cannot reactivate a revoked device identifier');
SELECT is(
  app_private.read_sync_change_page(pg_temp.uid(11), 1, 2)->>'next_seq', '2',
  'revoking one device leaves the other account device active');
SELECT ok(NOT has_table_privilege('authenticated', 'app_private.sync_changes', 'SELECT')
  AND NOT has_function_privilege('authenticated', 'app_private.read_sync_change_page(uuid,bigint,integer)', 'EXECUTE'),
  'mobile client receives no direct private schema grant');

SELECT * FROM finish();
ROLLBACK;
