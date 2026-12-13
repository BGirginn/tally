BEGIN;
SET LOCAL ROLE tally_data_owner;

CREATE FUNCTION app_private.personal_day_observations(
  owner_id uuid, target_tracker uuid, start_day date, end_exclusive date
)
RETURNS TABLE (
  metric_id uuid, kind app_data.metric_kind, id uuid, occurred_at timestamptz,
  bucket date, amount numeric, value_bool boolean
)
LANGUAGE sql STABLE STRICT SET search_path = ''
AS $$
  SELECT * FROM (
    SELECT v.metric_id, v.kind, e.id, e.occurred_at,
           coalesce(timer.day, e.local_date) AS bucket,
           coalesce(timer.seconds, v.value_num) AS amount, v.value_bool
    FROM app_data.entries e
    JOIN app_data.entry_values v ON (v.user_id, v.entry_id) = (e.user_id, e.id)
    LEFT JOIN LATERAL app_private.entry_timer_days(
      e.user_id, e.id,
      CASE WHEN e.source = 'timer' AND v.kind = 'duration' THEN v.value_num END,
      e.tz
    ) timer ON true
    WHERE e.user_id = owner_id AND e.tracker_id = target_tracker AND e.deleted_at IS NULL
      AND (e.local_date >= start_day AND e.local_date < end_exclusive
        OR (e.source = 'timer' AND v.kind = 'duration' AND EXISTS (
          -- Padding bounds the search across IANA offsets, including date-line changes.
          SELECT 1 FROM app_data.timer_segments s
          WHERE (s.user_id, s.entry_id) = (e.user_id, e.id)
            AND s.ended_at > ((start_day - 1)::timestamp AT TIME ZONE 'UTC')
            AND s.started_at < ((end_exclusive + 1)::timestamp AT TIME ZONE 'UTC')
        )))
  ) o
  WHERE o.bucket >= start_day AND o.bucket < end_exclusive;
$$;

CREATE FUNCTION app_private.group_day_observations(
  target_tracker uuid, start_day date, end_exclusive date, calendar_tz text
)
RETURNS TABLE (
  target_metric_id uuid, author_id uuid, record_id uuid, occurred_at timestamptz,
  kind app_data.metric_kind, bucket date, amount numeric
)
LANGUAGE sql STABLE STRICT SET search_path = ''
AS $$
  SELECT * FROM (
    SELECT o.target_metric_id, o.author_id, o.record_id, o.occurred_at, o.kind,
           coalesce(timer.day, (o.occurred_at AT TIME ZONE calendar_tz)::date) AS bucket,
           coalesce(timer.seconds, o.value_num) AS amount
    FROM app_private.visible_group_metric_observations(target_tracker) o
    LEFT JOIN LATERAL app_private.entry_timer_days(
      o.author_id, o.record_id,
      CASE WHEN o.source = 'timer' AND o.kind = 'duration' THEN o.value_num END,
      calendar_tz
    ) timer ON true
    WHERE ((o.occurred_at AT TIME ZONE calendar_tz)::date >= start_day
      AND (o.occurred_at AT TIME ZONE calendar_tz)::date < end_exclusive)
      OR (o.source = 'timer' AND o.kind = 'duration' AND EXISTS (
        SELECT 1 FROM app_data.timer_segments s
        WHERE (s.user_id, s.entry_id) = (o.author_id, o.record_id)
          AND s.ended_at > ((start_day - 1)::timestamp AT TIME ZONE 'UTC')
          AND s.started_at < ((end_exclusive + 1)::timestamp AT TIME ZONE 'UTC')
      ))
  ) o
  WHERE o.bucket >= start_day AND o.bucket < end_exclusive;
$$;

CREATE OR REPLACE FUNCTION app_private.personal_daily_rollup(
  target_tracker uuid, start_day date, end_exclusive date
)
RETURNS TABLE (
  metric_id uuid, day date, observed_count bigint, active_count bigint, true_count bigint,
  sum_num numeric, min_num numeric, max_num numeric, last_num numeric
)
LANGUAGE plpgsql STABLE SET search_path = ''
AS $$
DECLARE
  principal uuid := auth.uid();
BEGIN
  IF start_day IS NULL OR end_exclusive IS NULL OR NOT isfinite(start_day)
    OR NOT isfinite(end_exclusive) OR start_day >= end_exclusive THEN
    RAISE EXCEPTION 'Invalid rollup date interval' USING ERRCODE = '22023';
  END IF;
  IF NOT EXISTS (
    SELECT 1 FROM app_data.trackers t
    JOIN app_data.profiles p ON p.id = t.owner_user_id AND p.deleted_at IS NULL
    WHERE t.id = target_tracker AND t.scope = 'user' AND t.owner_user_id = principal
  ) THEN
    RETURN;
  END IF;

  RETURN QUERY
    SELECT o.metric_id, o.bucket, count(*),
           count(*) FILTER (WHERE CASE o.kind
             WHEN 'boolean' THEN o.value_bool
             WHEN 'counter' THEN o.amount > 0
             WHEN 'duration' THEN o.amount > 0
             ELSE true END),
           count(*) FILTER (WHERE o.value_bool),
           sum(o.amount), min(o.amount), max(o.amount),
           (array_agg(o.amount ORDER BY o.occurred_at DESC, o.id DESC))[1]
    FROM app_private.personal_day_observations(principal, target_tracker, start_day, end_exclusive) o
    GROUP BY o.metric_id, o.bucket;
END;
$$;

CREATE OR REPLACE FUNCTION app_private.group_daily_rollup(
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
    SELECT o.target_metric_id, o.bucket, sum(o.amount)
    FROM app_private.group_day_observations(target_tracker, start_day, end_exclusive, calendar_tz) o
    GROUP BY o.target_metric_id, o.bucket
    HAVING count(DISTINCT o.author_id) >= 3;
END;
$$;

-- The application resolves reference_day from the requested goal window and
-- supplies its clock. Neither parameter is directly callable by client roles.
CREATE FUNCTION app_private.goal_progress(
  target_goal uuid, reference_day date, as_of timestamptz
)
RETURNS TABLE (
  window_start date, end_exclusive date, timezone text, value numeric, has_data boolean,
  progress_ratio numeric, status text, visibility text
)
LANGUAGE plpgsql STABLE SET search_path = ''
AS $$
DECLARE
  principal uuid := auth.uid();
  definition app_data.goal_revisions%ROWTYPE;
  archived timestamptz;
  current_day date;
  through_day date;
  author_count bigint;
  observed_count bigint;
  closed boolean;
BEGIN
  IF reference_day IS NULL OR NOT isfinite(reference_day) OR as_of IS NULL OR NOT isfinite(as_of) THEN
    RAISE EXCEPTION 'Invalid goal reference day or clock' USING ERRCODE = '22023';
  END IF;

  SELECT r.* INTO definition
  FROM app_data.goal_revisions r
  JOIN app_data.trackers t ON t.id = r.tracker_id
  JOIN app_data.profiles p ON p.id = principal AND p.deleted_at IS NULL
  WHERE r.goal_id = target_goal AND r.effective_on <= reference_day
    AND (t.owner_user_id = principal OR (
      t.scope = 'group' AND t.archived_at IS NULL AND t.privacy_class = 'normal'
      AND EXISTS (SELECT 1 FROM app_data.memberships m
        WHERE m.group_id = t.group_id AND m.user_id = principal AND m.status = 'active')
    ))
  ORDER BY r.effective_on DESC, r.revision DESC LIMIT 1;
  IF NOT FOUND THEN
    RETURN;
  END IF;

  SELECT w.window_start, w.end_exclusive INTO window_start, end_exclusive
  FROM app_private.goal_window(definition.starts_on, definition.stops_on, definition.period,
    definition.repeats, definition.week_start, reference_day) w;
  IF NOT FOUND THEN
    RETURN;
  END IF;
  SELECT g.archived_at INTO archived FROM app_data.goals g WHERE g.id = definition.goal_id;
  IF archived IS NOT NULL AND window_start >= (archived AT TIME ZONE definition.tz)::date THEN
    RETURN;
  END IF;

  timezone := definition.tz;
  current_day := (as_of AT TIME ZONE definition.tz)::date;
  closed := current_day >= end_exclusive;
  through_day := least(end_exclusive, current_day + 1);
  visibility := 'available';

  IF definition.scope = 'group' THEN
    SELECT count(DISTINCT o.author_id), count(*),
           CASE WHEN definition.aggregation = 'sum' THEN sum(o.amount)
                ELSE count(DISTINCT o.bucket) FILTER (WHERE definition.kind NOT IN ('counter', 'duration')
                  OR o.amount > 0) END
    INTO author_count, observed_count, value
    FROM app_private.group_day_observations(definition.tracker_id, window_start, through_day, timezone) o
    WHERE o.target_metric_id = definition.metric_id AND o.occurred_at <= as_of;

    IF author_count < 3 THEN
      value := NULL;
      has_data := false;
      status := 'no_data';
      visibility := 'suppressed';
      RETURN NEXT;
      RETURN;
    END IF;
  ELSE
    WITH observations AS (
      SELECT * FROM app_private.personal_day_observations(
        principal, definition.tracker_id, window_start, through_day) o
      WHERE o.metric_id = definition.metric_id AND o.occurred_at <= as_of
    ), entries AS (
      SELECT o.id, o.occurred_at, sum(o.amount) AS amount, bool_or(o.value_bool) AS flag
      FROM observations o GROUP BY o.id, o.occurred_at
    )
    SELECT count(*),
      CASE definition.aggregation
        WHEN 'sum' THEN sum(e.amount)
        WHEN 'avg' THEN avg(e.amount)
        WHEN 'min' THEN min(e.amount)
        WHEN 'max' THEN max(e.amount)
        WHEN 'last' THEN (SELECT x.amount FROM entries x ORDER BY x.occurred_at DESC, x.id DESC LIMIT 1)
        WHEN 'ratio' THEN count(*) FILTER (WHERE e.flag)::numeric / nullif(count(*), 0)
        WHEN 'count_days' THEN (
          SELECT count(DISTINCT o.bucket) FROM observations o WHERE CASE definition.kind
            WHEN 'boolean' THEN o.value_bool
            WHEN 'counter' THEN o.amount > 0
            WHEN 'duration' THEN o.amount > 0
            ELSE true END
        )
      END
    INTO observed_count, value
    FROM entries e;
  END IF;

  has_data := observed_count > 0;
  IF NOT has_data AND definition.aggregation IN ('sum', 'count_days') THEN
    value := 0;
  END IF;
  SELECT e.progress_ratio, e.status INTO progress_ratio, status
  FROM app_private.evaluate_goal(value, has_data, definition.comparator,
    definition.target, definition.target_max, closed) e;
  RETURN NEXT;
END;
$$;

RESET ROLE;
COMMIT;
