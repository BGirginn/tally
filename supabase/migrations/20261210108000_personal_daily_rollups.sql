BEGIN;
SET LOCAL ROLE tally_data_owner;

CREATE FUNCTION app_private.timer_segment_is_consistent(
  started timestamptz, ended timestamptz, measured_ms integer
)
RETURNS boolean
LANGUAGE sql IMMUTABLE STRICT SET search_path = ''
AS $$
  SELECT isfinite(started) AND isfinite(ended) AND ended > started
    AND measured_ms BETWEEN 1 AND 86400000
    AND abs(extract(epoch FROM ended - started) * 1000 - measured_ms) <= 2000;
$$;

CREATE FUNCTION app_private.split_timer_segment(
  started timestamptz, ended timestamptz, measured_ms integer, calendar_tz text
)
RETURNS TABLE (day date, elapsed_ms bigint)
LANGUAGE plpgsql STABLE STRICT SET search_path = ''
AS $$
DECLARE
  boundaries timestamptz[] := ARRAY[started];
  probe timestamptz := started;
  next_probe timestamptz;
  old_offset interval := (started AT TIME ZONE calendar_tz) - (started AT TIME ZONE 'UTC');
  next_offset interval;
  low_bound timestamptz;
  high_bound timestamptz;
  midpoint timestamptz;
BEGIN
  IF NOT app_private.timer_segment_is_consistent(started, ended, measured_ms) THEN
    RAISE EXCEPTION 'Timer interval requires correction' USING ERRCODE = '22023';
  END IF;

  -- Split at UTC offset transitions before assigning civil dates. Some
  -- transitions skip midnight or move the clock back into the previous date.
  WHILE probe < ended LOOP
    next_probe := least(probe + interval '1 hour', ended);
    next_offset := (next_probe AT TIME ZONE calendar_tz) - (next_probe AT TIME ZONE 'UTC');
    IF old_offset <> next_offset THEN
      low_bound := probe;
      high_bound := next_probe;
      WHILE high_bound - low_bound > interval '1 microsecond' LOOP
        midpoint := low_bound + (high_bound - low_bound) / 2;
        IF (midpoint AT TIME ZONE calendar_tz) - (midpoint AT TIME ZONE 'UTC') = old_offset THEN
          low_bound := midpoint;
        ELSE
          high_bound := midpoint;
        END IF;
      END LOOP;
      IF high_bound < ended THEN
        boundaries := array_append(boundaries, high_bound);
      END IF;
    END IF;
    probe := next_probe;
    old_offset := next_offset;
  END LOOP;
  boundaries := array_append(boundaries, ended);

  RETURN QUERY
    WITH edges AS (
      SELECT edge AS span_start, lead(edge) OVER (ORDER BY edge) AS span_end
      FROM unnest(boundaries) AS cuts(edge)
    ), spans AS (
      SELECT span_start, span_start AT TIME ZONE calendar_tz AS local_start,
             (span_start AT TIME ZONE calendar_tz) + (span_end - span_start) AS local_end
      FROM edges WHERE span_end IS NOT NULL
    ), pieces AS (
      SELECT midnight::date AS bucket,
             span_start + (greatest(local_start, midnight) - local_start) AS began_at,
             extract(epoch FROM least(local_end, midnight + interval '1 day')
               - greatest(local_start, midnight)) * 1000000 AS overlap_us
      FROM spans
      CROSS JOIN LATERAL generate_series(date_trunc('day', local_start),
        date_trunc('day', local_end), interval '1 day') AS days(midnight)
      WHERE midnight < local_end
    ), weights AS (
      SELECT bucket, min(began_at) AS first_at, sum(overlap_us) * measured_ms AS weighted_us,
             extract(epoch FROM ended - started) * 1000000 AS wall_us
      FROM pieces GROUP BY bucket
    ), allocation AS (
      SELECT bucket, div(weighted_us, wall_us) AS floor_ms,
             row_number() OVER (ORDER BY mod(weighted_us, wall_us) DESC, first_at) AS priority
      FROM weights
    )
    SELECT bucket,
           (floor_ms + (priority <= measured_ms - sum(floor_ms) OVER ())::integer)::bigint
    FROM allocation ORDER BY bucket;
END;
$$;

-- A valid timer duration observation has exactly the measured segment total.
-- A corrected duration stays an ordinary value on the recorded entry day.
CREATE FUNCTION app_private.entry_timer_days(
  owner_id uuid, record_id uuid, canonical_seconds numeric, calendar_tz text
)
RETURNS TABLE (day date, seconds numeric)
LANGUAGE plpgsql STABLE STRICT SET search_path = ''
AS $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM app_data.timer_segments s
    WHERE (s.user_id, s.entry_id) = (owner_id, record_id)
    HAVING bool_and(app_private.timer_segment_is_consistent(s.started_at, s.ended_at, s.elapsed_ms))
      AND sum(s.elapsed_ms) = canonical_seconds * 1000
  ) THEN
    RETURN;
  END IF;

  RETURN QUERY
    SELECT part.day, sum(part.elapsed_ms) * 0.001
    FROM app_data.timer_segments s
    CROSS JOIN LATERAL
      app_private.split_timer_segment(s.started_at, s.ended_at, s.elapsed_ms, calendar_tz) part
    WHERE (s.user_id, s.entry_id) = (owner_id, record_id)
    GROUP BY part.day;
END;
$$;

CREATE FUNCTION app_private.personal_daily_rollup(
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
    WITH observations AS (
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
      WHERE e.user_id = principal AND e.tracker_id = target_tracker AND e.deleted_at IS NULL
        AND (e.local_date >= start_day AND e.local_date < end_exclusive
          OR (e.source = 'timer' AND v.kind = 'duration' AND EXISTS (
            -- Padding bounds the search across IANA offsets, including date-line changes.
            SELECT 1 FROM app_data.timer_segments s
            WHERE (s.user_id, s.entry_id) = (e.user_id, e.id)
              AND s.ended_at > ((start_day - 1)::timestamp AT TIME ZONE 'UTC')
              AND s.started_at < ((end_exclusive + 1)::timestamp AT TIME ZONE 'UTC')
          )))
    )
    SELECT o.metric_id, o.bucket, count(*),
           count(*) FILTER (WHERE CASE o.kind
             WHEN 'boolean' THEN o.value_bool
             WHEN 'counter' THEN o.amount > 0
             WHEN 'duration' THEN o.amount > 0
             ELSE true END),
           count(*) FILTER (WHERE o.value_bool),
           sum(o.amount), min(o.amount), max(o.amount),
           (array_agg(o.amount ORDER BY o.occurred_at DESC, o.id DESC))[1]
    FROM observations o
    WHERE o.bucket >= start_day AND o.bucket < end_exclusive
    GROUP BY o.metric_id, o.bucket;
END;
$$;

RESET ROLE;
COMMIT;
