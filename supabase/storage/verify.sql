-- Run in the disposable database only. Mirror the Storage API schema surface
-- used by policies.sql without depending on a running Storage service.
BEGIN;
CREATE EXTENSION IF NOT EXISTS pgtap WITH SCHEMA extensions;
SET LOCAL search_path = extensions, pg_catalog;
CREATE SCHEMA storage_fixture;
CREATE TABLE storage_fixture.buckets (
  id text PRIMARY KEY, name text, public boolean,
  file_size_limit bigint, allowed_mime_types text[]
);
CREATE TABLE storage_fixture.objects (bucket_id text, name text);
CREATE FUNCTION storage_fixture.foldername(path text) RETURNS text[]
LANGUAGE sql IMMUTABLE AS $$
  SELECT (string_to_array(path, '/'))[1:array_length(string_to_array(path, '/'), 1)-1]
$$;
ALTER TABLE storage_fixture.objects ENABLE ROW LEVEL SECURITY;
GRANT USAGE ON SCHEMA storage_fixture TO authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON storage_fixture.objects TO authenticated;

-- LOAD_POLICIES

SELECT plan(7);
SELECT is((SELECT count(*) FROM storage_fixture.buckets WHERE NOT public), 2::bigint, 'both buckets are private');
SELECT is((SELECT file_size_limit FROM storage_fixture.buckets WHERE id='avatars'), 2097152::bigint, 'avatar limit');
SELECT is((SELECT file_size_limit FROM storage_fixture.buckets WHERE id='exports'), 52428800::bigint, 'export limit');
SET LOCAL ROLE authenticated;
SET LOCAL request.jwt.claim.sub = '00000000-0000-4000-8000-000000000001';
INSERT INTO storage_fixture.objects VALUES
 ('avatars','00000000-0000-4000-8000-000000000001/avatar.png'),
 ('exports','00000000-0000-4000-8000-000000000001/export.json');
SELECT is((SELECT count(*) FROM storage_fixture.objects), 2::bigint, 'owner sees both objects');
SET LOCAL request.jwt.claim.sub = '00000000-0000-4000-8000-000000000002';
SELECT is((SELECT count(*) FROM storage_fixture.objects), 0::bigint, 'other account sees neither object');
SELECT throws_ok($$INSERT INTO storage_fixture.objects VALUES
 ('avatars','00000000-0000-4000-8000-000000000001/other.png')$$,
 '42501', NULL, 'cross-account avatar rejected');
WITH removed AS (DELETE FROM storage_fixture.objects RETURNING name)
SELECT is((SELECT count(*) FROM removed), 0::bigint, 'cross-account deletion is ineffective');
SELECT * FROM finish();
ROLLBACK;
