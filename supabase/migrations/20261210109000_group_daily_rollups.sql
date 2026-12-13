BEGIN;
SET LOCAL ROLE tally_data_owner;

CREATE FUNCTION app_private.visible_group_metric_observations(target_tracker uuid)
RETURNS TABLE (
  target_metric_id uuid, value_num numeric, trust smallint, edited boolean,
  author_id uuid, record_id uuid, occurred_at timestamptz,
  kind app_data.metric_kind, source app_data.entry_source
)
LANGUAGE plpgsql STABLE SET search_path = ''
AS $$
BEGIN
  RETURN QUERY
  SELECT b.target_metric_id, v.value_num, e.trust, e.edited_at IS NOT NULL,
         e.user_id, e.id, e.occurred_at, v.kind, e.source
  FROM app_data.entry_shares s
  JOIN app_data.memberships viewer ON viewer.group_id = s.group_id
    AND viewer.user_id = auth.uid() AND viewer.status = 'active'
  JOIN app_data.profiles viewer_profile ON viewer_profile.id = viewer.user_id
    AND viewer_profile.deleted_at IS NULL
  JOIN app_data.memberships author ON author.group_id = s.group_id
    AND author.user_id = s.user_id AND author.status = 'active' AND author.join_epoch = s.join_epoch
  JOIN app_data.profiles author_profile ON author_profile.id = author.user_id
    AND author_profile.deleted_at IS NULL
  JOIN app_data.participations participation ON participation.tracker_id = s.target_tracker_id
    AND participation.user_id = s.user_id AND participation.active
  JOIN app_data.entries e ON e.user_id = s.user_id AND e.id = s.entry_id
  JOIN app_data.share_metric_bindings b ON b.share_id = s.id
  JOIN app_private.eligible_metric_mappings m ON m.id = b.mapping_id
  JOIN app_data.entry_values v ON v.user_id = b.user_id AND v.entry_id = b.entry_id
    AND v.metric_id = b.source_metric_id AND v.metric_revision = m.source_revision
  WHERE s.target_tracker_id = target_tracker AND s.revoked_at IS NULL AND e.deleted_at IS NULL
    AND e.source IN ('manual', 'timer')
    AND NOT EXISTS (
      SELECT 1 FROM app_data.blocks block
      WHERE (block.blocker_id = viewer.user_id AND block.blocked_id = author.user_id)
         OR (block.blocker_id = author.user_id AND block.blocked_id = viewer.user_id)
    );
END;
$$;

CREATE OR REPLACE FUNCTION app_private.group_metric_contributions(target_tracker uuid)
RETURNS TABLE (target_metric_id uuid, value_num numeric, trust smallint, edited boolean)
LANGUAGE sql STABLE SET search_path = ''
AS $$
  SELECT o.target_metric_id, o.value_num, o.trust, o.edited
  FROM app_private.visible_group_metric_observations(target_tracker) o;
$$;

-- The caller must supply the timezone of the stored group calendar window.
-- Keep this invoker helper internal. Public windows, caching and disclosure
-- rules belong to the API layer and must not accept a caller-selected timezone.
CREATE FUNCTION app_private.group_daily_rollup(
  target_tracker uuid, start_day date, end_exclusive date, calendar_tz text
)
RETURNS TABLE (metric_id uuid, day date, sum_num numeric)
LANGUAGE plpgsql STABLE SET search_path = ''
AS $$
BEGIN
  IF start_day IS NULL OR end_exclusive IS NULL OR NOT isfinite(start_day)
    OR NOT isfinite(end_exclusive) OR start_day >= end_exclusive
    OR calendar_tz IS NULL OR NOT app_private.is_timezone_name(calendar_tz) THEN
    RAISE EXCEPTION 'Invalid group calendar window' USING ERRCODE = '22023';
  END IF;

  RETURN QUERY
    WITH observations AS (
      SELECT o.target_metric_id, o.author_id,
             coalesce(timer.day, (o.occurred_at AT TIME ZONE calendar_tz)::date) AS bucket,
             coalesce(timer.seconds, o.value_num) AS amount
      FROM app_private.visible_group_metric_observations(target_tracker) o
      LEFT JOIN LATERAL app_private.entry_timer_days(
        o.author_id, o.record_id,
        CASE WHEN o.source = 'timer' AND o.kind = 'duration' THEN o.value_num END,
        calendar_tz
      ) timer ON true
    )
    SELECT o.target_metric_id, o.bucket, sum(o.amount)
    FROM observations o
    WHERE o.bucket >= start_day AND o.bucket < end_exclusive
    GROUP BY o.target_metric_id, o.bucket
    HAVING count(DISTINCT o.author_id) >= 3;
END;
$$;

RESET ROLE;
COMMIT;
