BEGIN;
SET LOCAL ROLE tally_data_owner;

-- Server-derived milestone badges (7 / 30 / 100 / 365 streak days), never granted on sensitive trackers.
CREATE TABLE app_data.user_badges (
  user_id uuid NOT NULL REFERENCES app_data.profiles (id) ON DELETE CASCADE,
  badge_key text NOT NULL CHECK (
    badge_key IN ('streak_7', 'streak_30', 'streak_100', 'streak_365')
  ),
  earned_at timestamptz NOT NULL DEFAULT now(),
  revoked_at timestamptz,
  PRIMARY KEY (user_id, badge_key)
);

ALTER TABLE app_data.user_badges ENABLE ROW LEVEL SECURITY;
ALTER TABLE app_data.user_badges FORCE ROW LEVEL SECURITY;

GRANT SELECT ON app_data.user_badges TO authenticated;

RESET ROLE;

CREATE POLICY user_badges_read_self ON app_data.user_badges
  FOR SELECT TO authenticated USING (user_id = (SELECT auth.uid()) AND revoked_at IS NULL);
CREATE POLICY user_badges_owner_all ON app_data.user_badges
  FOR ALL TO tally_data_owner USING (true) WITH CHECK (true);
CREATE POLICY snapshot_sessions_owner_all ON app_private.snapshot_sessions
  FOR ALL TO tally_data_owner USING (true) WITH CHECK (true);
CREATE POLICY sync_heads_owner_all ON app_private.sync_heads
  FOR ALL TO tally_data_owner USING (true) WITH CHECK (true);
CREATE POLICY sync_changes_owner_all ON app_private.sync_changes
  FOR ALL TO tally_data_owner USING (true) WITH CHECK (true);
CREATE POLICY sync_receipts_owner_all ON app_private.sync_receipts
  FOR ALL TO tally_data_owner USING (true) WITH CHECK (true);

GRANT USAGE, CREATE ON SCHEMA tally_api TO tally_data_owner;
SET LOCAL ROLE tally_data_owner;

CREATE FUNCTION tally_api.badges_recompute_v1(p_tracker_id uuid)
RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER SET search_path = ''
AS $$
DECLARE
  principal uuid := app_private.sync_principal();
  tracker_rec app_data.trackers%ROWTYPE;
  max_streak integer := 0;
  milestone record;
  active_badges text[] := '{}';
BEGIN
  SELECT * INTO tracker_rec
  FROM app_data.trackers t
  WHERE t.id = p_tracker_id AND t.owner_user_id = principal AND t.scope = 'user';

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Personal tracker ownership required' USING ERRCODE = '42501';
  END IF;

  IF tracker_rec.privacy_class = 'sensitive' THEN
    UPDATE app_data.user_badges
    SET revoked_at = coalesce(revoked_at, pg_catalog.clock_timestamp())
    WHERE user_id = principal AND revoked_at IS NULL;
    RETURN '[]'::jsonb;
  END IF;

  WITH distinct_days AS (
    SELECT DISTINCT e.local_date AS d
    FROM app_data.entries e
    WHERE e.user_id = principal
      AND e.tracker_id = p_tracker_id
      AND e.deleted_at IS NULL
  ),
  grouped AS (
    SELECT d, d - (row_number() OVER (ORDER BY d))::integer AS grp
    FROM distinct_days
  ),
  runs AS (
    SELECT count(*)::integer AS run_len
    FROM grouped
    GROUP BY grp
  )
  SELECT coalesce(max(run_len), 0) INTO max_streak FROM runs;

  FOR milestone IN
    SELECT * FROM (VALUES
      ('streak_7', 7),
      ('streak_30', 30),
      ('streak_100', 100),
      ('streak_365', 365)
    ) AS t(key_name, min_days)
  LOOP
    IF max_streak >= milestone.min_days THEN
      INSERT INTO app_data.user_badges (user_id, badge_key, earned_at, revoked_at)
      VALUES (principal, milestone.key_name, pg_catalog.clock_timestamp(), NULL)
      ON CONFLICT (user_id, badge_key) DO UPDATE
      SET revoked_at = NULL;
      active_badges := array_append(active_badges, milestone.key_name);
    ELSE
      UPDATE app_data.user_badges
      SET revoked_at = coalesce(revoked_at, pg_catalog.clock_timestamp())
      WHERE user_id = principal
        AND badge_key = milestone.key_name
        AND revoked_at IS NULL;
    END IF;
  END LOOP;

  RETURN to_jsonb(active_badges);
END;
$$;

-- Retention pruning helper for expired snapshot sessions and historical sync logs.
CREATE FUNCTION app_private.prune_expired_sync_state(
  p_change_retention_days integer DEFAULT 90,
  p_receipt_retention_days integer DEFAULT 90
)
RETURNS jsonb
LANGUAGE plpgsql SET search_path = ''
AS $$
DECLARE
  now_ts timestamptz := pg_catalog.clock_timestamp();
  expired_snapshots bigint := 0;
  pruned_changes bigint := 0;
  pruned_receipts bigint := 0;
BEGIN
  IF p_change_retention_days < 7 OR p_receipt_retention_days < 7 THEN
    RAISE EXCEPTION 'Retention window too short' USING ERRCODE = '22023';
  END IF;

  DELETE FROM app_private.snapshot_sessions
  WHERE expires_at <= now_ts;
  GET DIAGNOSTICS expired_snapshots = ROW_COUNT;

  WITH cutoff AS (
    SELECT c.user_id, max(c.seq) AS max_expired_seq
    FROM app_private.sync_changes c
    WHERE c.created_at < now_ts - make_interval(days => p_change_retention_days)
    GROUP BY c.user_id
  )
  UPDATE app_private.sync_heads h
  SET retention_floor = greatest(h.retention_floor, least(h.high_seq, cutoff.max_expired_seq))
  FROM cutoff
  WHERE h.user_id = cutoff.user_id;

  DELETE FROM app_private.sync_changes c
  USING app_private.sync_heads h
  WHERE c.user_id = h.user_id
    AND c.seq <= h.retention_floor
    AND c.created_at < now_ts - make_interval(days => p_change_retention_days);
  GET DIAGNOSTICS pruned_changes = ROW_COUNT;

  DELETE FROM app_private.sync_receipts r
  WHERE r.created_at < now_ts - make_interval(days => p_receipt_retention_days);
  GET DIAGNOSTICS pruned_receipts = ROW_COUNT;

  RETURN pg_catalog.jsonb_build_object(
    'expired_snapshots', expired_snapshots,
    'pruned_changes', pruned_changes,
    'pruned_receipts', pruned_receipts
  );
END;
$$;

REVOKE ALL ON FUNCTION
  tally_api.badges_recompute_v1(uuid),
  app_private.prune_expired_sync_state(integer, integer)
FROM PUBLIC, anon, authenticated, service_role;

GRANT EXECUTE ON FUNCTION tally_api.badges_recompute_v1(uuid) TO authenticated;

RESET ROLE;
REVOKE CREATE ON SCHEMA tally_api FROM tally_data_owner;
NOTIFY pgrst, 'reload schema';
COMMIT;
