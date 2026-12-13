BEGIN;
CREATE EXTENSION IF NOT EXISTS pgtap WITH SCHEMA extensions;
SET LOCAL search_path = extensions, pg_catalog;

SELECT plan(9);

INSERT INTO auth.users (id) VALUES ('00000000-0000-4000-8000-000000000951');
INSERT INTO app_data.profiles (id, display_name, tz, locale)
VALUES ('00000000-0000-4000-8000-000000000951', 'Streak Tester', 'UTC', 'en');

INSERT INTO app_data.trackers (id, scope, owner_user_id, name, privacy_class) VALUES
  ('00000000-0000-4000-8000-000000000961', 'user', '00000000-0000-4000-8000-000000000951', 'Study', 'normal'),
  ('00000000-0000-4000-8000-000000000962', 'user', '00000000-0000-4000-8000-000000000951', 'Weight', 'sensitive');

-- Insert 7 consecutive days of entries on normal tracker.
INSERT INTO app_data.entries (user_id, tracker_id, tracker_version, id, occurred_at, tz, utc_offset_minutes, local_date)
SELECT
  '00000000-0000-4000-8000-000000000951',
  '00000000-0000-4000-8000-000000000961',
  1,
  pg_catalog.gen_random_uuid(),
  (DATE '2026-12-01' + n) + TIME '10:00:00',
  'UTC',
  0,
  DATE '2026-12-01' + n
FROM generate_series(0, 6) AS n;

-- Insert 7 consecutive days on sensitive tracker too.
INSERT INTO app_data.entries (user_id, tracker_id, tracker_version, id, occurred_at, tz, utc_offset_minutes, local_date)
SELECT
  '00000000-0000-4000-8000-000000000951',
  '00000000-0000-4000-8000-000000000962',
  1,
  pg_catalog.gen_random_uuid(),
  (DATE '2026-12-01' + n) + TIME '10:00:00',
  'UTC',
  0,
  DATE '2026-12-01' + n
FROM generate_series(0, 6) AS n;

SET LOCAL ROLE authenticated;
SET LOCAL request.jwt.claim.sub = '00000000-0000-4000-8000-000000000951';
SET LOCAL request.jwt.claims = '{"sub":"00000000-0000-4000-8000-000000000951","role":"authenticated"}';

-- 1 & 2. Normal 7-day streak awards streak_7; sensitive tracker awards none.
SELECT is(
  tally_api.badges_recompute_v1('00000000-0000-4000-8000-000000000961'),
  '["streak_7"]'::jsonb,
  'badges_recompute_v1 awards streak_7 on normal tracker'
);
RESET ROLE;
SELECT is(
  (SELECT count(*) FROM app_data.user_badges WHERE user_id = '00000000-0000-4000-8000-000000000951' AND revoked_at IS NULL),
  1::bigint,
  'user_badges has 1 active badge'
);

-- 3. Deleting one entry in the streak revokes streak_7 on recompute.
UPDATE app_data.entries
SET deleted_at = now()
WHERE user_id = '00000000-0000-4000-8000-000000000951'
  AND tracker_id = '00000000-0000-4000-8000-000000000961'
  AND local_date = DATE '2026-12-04';

SET LOCAL ROLE authenticated;
SELECT is(
  tally_api.badges_recompute_v1('00000000-0000-4000-8000-000000000961'),
  '[]'::jsonb,
  'deleting entry revokes streak_7 badge'
);

-- 4. Sensitive tracker does not award badges.
SELECT is(
  tally_api.badges_recompute_v1('00000000-0000-4000-8000-000000000962'),
  '[]'::jsonb,
  'sensitive tracker never awards milestone badge'
);

-- 5. Sync retention helper executes cleanly and validates minimum days.
RESET ROLE;
SELECT throws_ok(
  $$SELECT app_private.prune_expired_sync_state(1, 1)$$,
  '22023', NULL, 'prune_expired_sync_state rejects < 7 day window'
);

-- A second run must leave the recent change and receipt available.
SET LOCAL ROLE tally_data_owner;
INSERT INTO app_private.sync_heads(user_id, high_seq)
VALUES ('00000000-0000-4000-8000-000000000951', 2)
ON CONFLICT (user_id) DO UPDATE SET high_seq = 2;

INSERT INTO app_private.sync_changes
  (user_id, seq, kind, entity_type, entity_id, revision, created_at)
SELECT '00000000-0000-4000-8000-000000000951', n, 'upsert', 'entry',
  gen_random_uuid(), 1, now() - CASE n WHEN 1 THEN interval '91 days' ELSE interval '1 day' END
FROM generate_series(1, 2) n;

INSERT INTO app_private.sync_receipts
  (user_id, mutation_id, request_hash, status, entity_id, revision, created_at)
SELECT user_id, gen_random_uuid(), decode(repeat('ab', 32), 'hex'), 'applied',
  entity_id, revision, created_at
FROM app_private.sync_changes WHERE user_id = '00000000-0000-4000-8000-000000000951';

DO $$
BEGIN
  PERFORM app_private.prune_expired_sync_state();
  PERFORM app_private.prune_expired_sync_state();
END;
$$;

SELECT is((SELECT retention_floor FROM app_private.sync_heads
  WHERE user_id = '00000000-0000-4000-8000-000000000951'), 1::bigint, 'floor advances only past expired changes');
SELECT is((SELECT array_agg(seq) FROM app_private.sync_changes
  WHERE user_id = '00000000-0000-4000-8000-000000000951'), ARRAY[2::bigint], 'newer change survives replay');
SELECT is((SELECT count(*) FROM app_private.sync_receipts
  WHERE user_id = '00000000-0000-4000-8000-000000000951'), 1::bigint, 'one receipt survives');
SELECT ok((SELECT created_at > now() - interval '2 days' FROM app_private.sync_receipts
  WHERE user_id = '00000000-0000-4000-8000-000000000951'), 'surviving receipt is recent');
RESET ROLE;

SELECT * FROM finish();
ROLLBACK;
