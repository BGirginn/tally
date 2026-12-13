BEGIN;
CREATE EXTENSION IF NOT EXISTS pgtap WITH SCHEMA extensions;
SET LOCAL search_path = extensions, pg_catalog;
SELECT plan(16);

CREATE FUNCTION pg_temp.uid(n integer) RETURNS uuid LANGUAGE sql IMMUTABLE AS $$
  SELECT ('00000000-0000-4000-8000-' || lpad((1200 + n)::text, 12, '0'))::uuid;
$$;
CREATE FUNCTION pg_temp.sign_in(n integer) RETURNS void LANGUAGE plpgsql AS $$
BEGIN
  PERFORM set_config('request.jwt.claim.sub', pg_temp.uid(n)::text, true);
  PERFORM set_config('request.jwt.claims', jsonb_build_object('sub', pg_temp.uid(n), 'role', 'authenticated')::text, true);
END;
$$;
INSERT INTO auth.users (id) SELECT pg_temp.uid(n) FROM generate_series(1, 2) n;
INSERT INTO app_data.profiles (id, display_name, tz, locale)
SELECT pg_temp.uid(n), 'Cursor fixture', 'UTC', 'en' FROM generate_series(1, 2) n;
INSERT INTO app_data.trackers (id, scope, owner_user_id, name)
VALUES (pg_temp.uid(10), 'user', pg_temp.uid(1), 'Personal');
INSERT INTO app_data.metrics (id, tracker_id, key, kind, dimension_key)
VALUES (pg_temp.uid(20), pg_temp.uid(10), 'pages', 'number', 'pages');
INSERT INTO app_data.metric_revisions (tracker_id, metric_id, revision, kind, label)
VALUES (pg_temp.uid(10), pg_temp.uid(20), 1, 'number', 'Pages');

SELECT pg_temp.sign_in(1);
SELECT app_private.register_sync_device(pg_temp.uid(3));
SELECT app_private.register_sync_device(pg_temp.uid(4));
SELECT app_private.upsert_entry_sync(pg_temp.uid(3), pg_temp.uid(40), 0, '{}', jsonb_build_object(
  'id', pg_temp.uid(30), 'tracker_id', pg_temp.uid(10), 'occurred_at', '2026-12-09T12:00:00Z',
  'timezone', 'UTC', 'utc_offset_minutes', 0, 'local_date', '2026-12-09', 'capture_mode', 'manual',
  'values', jsonb_build_array(jsonb_build_object('type', 'number', 'metric_id', pg_temp.uid(20), 'value', '1'))
));
CREATE TEMP TABLE session AS SELECT (app_private.start_sync_snapshot(pg_temp.uid(3))->>'snapshot_id')::uuid AS id;
CREATE TEMP TABLE first_page AS SELECT app_private.read_sync_snapshot_page(pg_temp.uid(3), id, NULL, 1) AS value FROM session;
CREATE TEMP TABLE final_page AS
SELECT app_private.read_sync_snapshot_page(pg_temp.uid(3), id, value->>'next_page_token', 1) AS value
FROM session CROSS JOIN first_page;
SELECT ok((SELECT (value->>'has_more')::boolean AND (value ? 'next_page_token') AND NOT (value ? 'next_item')
  FROM first_page), 'transport page issues a signed page token without a raw position');
SELECT ok((SELECT NOT (value->>'has_more')::boolean AND (value ? 'tail_cursor') AND NOT (value ? 'tail_seq')
  FROM final_page), 'final page issues a distinct signed pull token');

SELECT app_private.delete_entry_sync(pg_temp.uid(3), pg_temp.uid(41), pg_temp.uid(30), 1, '{}');
CREATE TEMP TABLE pull AS
SELECT app_private.pull_sync_page(pg_temp.uid(3), value->>'tail_cursor', 1) AS value FROM final_page;
SELECT is((SELECT value->'changes'->0->>'kind' FROM pull), 'delete', 'pull token resumes after original watermark');
SELECT ok((SELECT NOT (value ? 'high_seq') AND NOT (value ? 'next_seq') FROM pull),
  'pull response contains no raw top-level position');
SELECT is((SELECT jsonb_array_length(app_private.pull_sync_page(pg_temp.uid(3), value->>'next_cursor', 1)->'changes')
  FROM pull), 0, 'freshly returned pull token is usable');

SELECT throws_ok(
  $$SELECT app_private.pull_sync_page(pg_temp.uid(3), value->>'next_page_token', 1) FROM first_page$$,
  '22023', NULL, 'page token cannot be used as a pull cursor');
SELECT throws_ok(
  $$SELECT app_private.read_sync_snapshot_page(pg_temp.uid(3), pg_temp.uid(99), value->>'next_page_token', 1)
    FROM first_page$$,
  '22023', NULL, 'page token is bound to its snapshot ID');
SELECT throws_ok(
  $$SELECT app_private.pull_sync_page(pg_temp.uid(4), value->>'tail_cursor', 1) FROM final_page$$,
  '22023', NULL, 'same account but different device cannot use the cursor');
SELECT throws_ok(
  $$SELECT app_private.pull_sync_page(pg_temp.uid(3),
    regexp_replace(value->>'tail_cursor', '^([^.]+\.[^.]+\.[^.]+)\.[0-9]+', '\1.0'), 1)
    FROM final_page$$,
  '22023', NULL, 'modifying the signed position is rejected');
SELECT throws_ok($$SELECT app_private.pull_sync_page(pg_temp.uid(3), 'malformed', 1)$$,
  '22023', NULL, 'malformed cursor becomes a client error');
SELECT pg_temp.sign_in(2);
SELECT app_private.register_sync_device(pg_temp.uid(3));
SELECT throws_ok(
  $$SELECT app_private.pull_sync_page(pg_temp.uid(3), value->>'tail_cursor', 1) FROM final_page$$,
  '22023', NULL, 'account binding also applies if two accounts register the same device UUID');

SELECT pg_temp.sign_in(1);
SELECT app_private.rotate_sync_cursor_key();
SELECT lives_ok($$SELECT app_private.pull_sync_page(pg_temp.uid(3), value->>'tail_cursor', 1) FROM final_page$$,
  'key rotation preserves valid in-flight cursors');
CREATE TEMP TABLE old_key_expired AS SELECT value FROM final_page;
UPDATE app_private.sync_cursor_keys SET verify_until = statement_timestamp() - interval '1 second' WHERE verify_until IS NOT NULL;
SELECT throws_ok(
  $$SELECT app_private.pull_sync_page(pg_temp.uid(3), value->>'tail_cursor', 1) FROM old_key_expired$$,
  'PT410', NULL, 'retired expired signing key requires a fresh snapshot');
SELECT throws_ok(
  $$SELECT app_private.pull_sync_page(pg_temp.uid(3), app_private.sign_sync_cursor(pg_temp.uid(3),
    'pull', 2, NULL, statement_timestamp() - interval '1 second'), 1)$$,
  'PT410', NULL, 'authenticated cursor expires at its signed deadline');
SELECT app_private.revoke_sync_device(pg_temp.uid(3));
SELECT throws_ok(
  $$SELECT app_private.pull_sync_page(pg_temp.uid(3), value->>'tail_cursor', 1) FROM final_page$$,
  '42501', NULL, 'device revocation takes precedence over cursor validity');
SELECT ok(NOT has_function_privilege('authenticated', 'app_private.sign_sync_cursor(uuid,text,bigint,uuid,timestamptz)', 'EXECUTE')
  AND NOT has_table_privilege('service_role', 'app_private.sync_cursor_keys', 'SELECT'),
  'no application client role can mint cursors or read direct key material');

SELECT * FROM finish();
ROLLBACK;
