BEGIN;
SET LOCAL ROLE tally_data_owner;

CREATE TYPE app_data.goal_period AS ENUM ('day', 'week', 'month', 'year', 'custom');
CREATE TYPE app_data.goal_comparator AS ENUM ('gte', 'lte', 'eq', 'between');
CREATE TYPE app_data.goal_aggregation AS ENUM ('sum', 'avg', 'min', 'max', 'last', 'count_days', 'ratio');

CREATE FUNCTION app_private.goal_window(
  starts_on date, stops_on date, period app_data.goal_period,
  repeats boolean, week_start integer, reference_day date
)
RETURNS TABLE (window_start date, end_exclusive date)
LANGUAGE plpgsql IMMUTABLE SET search_path = ''
AS $$
DECLARE
  step_months integer;
  month_offset integer;
BEGIN
  IF NOT coalesce(isfinite(starts_on) AND isfinite(reference_day)
    AND week_start BETWEEN 1 AND 7 AND period IS NOT NULL AND repeats IS NOT NULL
    AND (stops_on IS NULL OR (isfinite(stops_on) AND stops_on > starts_on))
    AND (period <> 'custom' OR (stops_on IS NOT NULL AND NOT repeats)), false) THEN
    RAISE EXCEPTION 'Invalid goal calendar' USING ERRCODE = '22023';
  END IF;
  IF reference_day < starts_on OR reference_day >= stops_on THEN
    RETURN;
  END IF;

  window_start := starts_on;
  CASE period
    WHEN 'day' THEN
      IF repeats THEN
        window_start := reference_day;
      END IF;
      end_exclusive := window_start + 1;
    WHEN 'week' THEN
      IF repeats THEN
        window_start := greatest(starts_on,
          reference_day - (extract(isodow FROM reference_day)::integer - week_start + 7) % 7);
      END IF;
      end_exclusive := window_start + (week_start - extract(isodow FROM window_start)::integer + 6) % 7 + 1;
    WHEN 'custom' THEN
      end_exclusive := stops_on;
    ELSE
      step_months := CASE WHEN period = 'month' THEN 1 ELSE 12 END;
      month_offset := 0;
      IF repeats THEN
        month_offset := ((extract(year FROM reference_day) - extract(year FROM starts_on)) * 12
          + extract(month FROM reference_day) - extract(month FROM starts_on))::integer;
        month_offset := (month_offset / step_months) * step_months;
        window_start := (starts_on + make_interval(months => month_offset))::date;
        IF window_start > reference_day THEN
          month_offset := month_offset - step_months;
          window_start := (starts_on + make_interval(months => month_offset))::date;
        END IF;
      END IF;
      end_exclusive := (starts_on + make_interval(months => month_offset + step_months))::date;
  END CASE;

  end_exclusive := least(end_exclusive, stops_on);
  IF reference_day < end_exclusive THEN
    RETURN NEXT;
  END IF;
END;
$$;

CREATE FUNCTION app_private.evaluate_goal(
  amount numeric, has_data boolean, comparator app_data.goal_comparator,
  target numeric, target_max numeric, closed boolean
)
RETURNS TABLE (progress_ratio numeric, status text)
LANGUAGE sql IMMUTABLE SET search_path = ''
AS $$
  WITH result AS (
    SELECT CASE comparator
      WHEN 'gte' THEN amount >= target
      WHEN 'lte' THEN amount <= target
      WHEN 'eq' THEN amount = target
      WHEN 'between' THEN amount BETWEEN target AND target_max
    END AS matches
  )
  SELECT CASE WHEN has_data AND comparator = 'gte' AND target > 0
               THEN least(1, greatest(0, amount / nullif(target, 0))) END,
         CASE WHEN NOT has_data THEN 'no_data'
              WHEN closed AND matches THEN 'completed'
              WHEN closed THEN 'failed'
              WHEN matches THEN 'on_track'
              WHEN comparator <> 'gte' AND amount > coalesce(target_max, target) THEN 'at_risk'
              ELSE 'in_progress' END
  FROM result;
$$;

ALTER TABLE app_data.trackers ADD UNIQUE (id, scope);

CREATE TABLE app_data.goals (
  id uuid PRIMARY KEY,
  tracker_id uuid NOT NULL,
  scope app_data.tracker_scope NOT NULL,
  latest_revision integer NOT NULL DEFAULT 0 CHECK (latest_revision >= 0),
  archived_at timestamptz,
  FOREIGN KEY (tracker_id, scope) REFERENCES app_data.trackers (id, scope) ON DELETE CASCADE,
  UNIQUE (id, tracker_id, scope)
);
CREATE INDEX goals_tracker_idx ON app_data.goals (tracker_id);

CREATE TABLE app_data.goal_revisions (
  goal_id uuid NOT NULL,
  tracker_id uuid NOT NULL,
  scope app_data.tracker_scope NOT NULL,
  revision integer NOT NULL CHECK (revision > 0),
  metric_id uuid NOT NULL,
  metric_revision integer NOT NULL,
  kind app_data.metric_kind NOT NULL,
  aggregation app_data.goal_aggregation NOT NULL,
  comparator app_data.goal_comparator NOT NULL,
  target numeric NOT NULL CHECK (abs(target) < 1000000000000000000 AND scale(trim_scale(target)) <= 9),
  target_max numeric CHECK (abs(target_max) < 1000000000000000000 AND scale(trim_scale(target_max)) <= 9),
  period app_data.goal_period NOT NULL,
  repeats boolean NOT NULL,
  starts_on date NOT NULL CHECK (isfinite(starts_on)),
  stops_on date CHECK (isfinite(stops_on) AND stops_on > starts_on),
  effective_on date NOT NULL CHECK (isfinite(effective_on)),
  tz text NOT NULL CHECK (app_private.is_timezone_name(tz)),
  week_start smallint NOT NULL CHECK (week_start BETWEEN 1 AND 7),
  PRIMARY KEY (goal_id, revision),
  FOREIGN KEY (goal_id, tracker_id, scope) REFERENCES app_data.goals (id, tracker_id, scope) ON DELETE CASCADE,
  FOREIGN KEY (tracker_id, metric_id, kind) REFERENCES app_data.metrics (tracker_id, id, kind),
  FOREIGN KEY (tracker_id, metric_id, metric_revision)
    REFERENCES app_data.metric_revisions (tracker_id, metric_id, revision),
  CHECK (effective_on >= starts_on AND (stops_on IS NULL OR effective_on < stops_on)),
  CHECK (period <> 'custom' OR (stops_on IS NOT NULL AND NOT repeats)),
  CHECK ((comparator = 'between') = (target_max IS NOT NULL)),
  CHECK (target_max IS NULL OR target_max >= target),
  CHECK (aggregation <> 'count_days' OR (
    target >= 0 AND target = trunc(target) AND (target_max IS NULL OR target_max = trunc(target_max))
  )),
  CHECK (aggregation <> 'ratio' OR (target BETWEEN 0 AND 1 AND (target_max IS NULL OR target_max <= 1))),
  CHECK (scope <> 'group' OR (kind IN ('number', 'counter', 'duration', 'distance')
    AND aggregation IN ('sum', 'count_days'))),
  CHECK (CASE kind
    WHEN 'number' THEN aggregation IN ('sum', 'avg', 'min', 'max', 'last', 'count_days')
    WHEN 'counter' THEN aggregation IN ('sum', 'count_days')
    WHEN 'duration' THEN aggregation IN ('sum', 'avg', 'min', 'max', 'count_days')
    WHEN 'distance' THEN aggregation IN ('sum', 'avg', 'max', 'count_days')
    WHEN 'mass' THEN aggregation IN ('avg', 'min', 'max', 'last', 'count_days')
    WHEN 'energy' THEN aggregation IN ('sum', 'avg', 'count_days')
    WHEN 'boolean' THEN aggregation IN ('count_days', 'ratio')
    ELSE false END)
);

CREATE FUNCTION app_private.reserve_goal_revision()
RETURNS trigger
LANGUAGE plpgsql SET search_path = ''
AS $$
DECLARE
  previous app_data.goal_revisions%ROWTYPE;
BEGIN
  UPDATE app_data.goals SET latest_revision = NEW.revision
  WHERE id = NEW.goal_id AND latest_revision = NEW.revision - 1 AND archived_at IS NULL;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Goal revision is stale or unavailable' USING ERRCODE = '55000';
  END IF;
  IF NOT EXISTS (
    SELECT 1 FROM app_private.goal_window(NEW.starts_on, NEW.stops_on, NEW.period,
      NEW.repeats, NEW.week_start, NEW.effective_on) w WHERE w.window_start = NEW.effective_on
  ) THEN
    RAISE EXCEPTION 'Goal revision must start on its window boundary' USING ERRCODE = '23514';
  END IF;
  IF NEW.revision > 1 THEN
    SELECT * INTO STRICT previous FROM app_data.goal_revisions
    WHERE goal_id = NEW.goal_id AND revision = NEW.revision - 1;
    IF NEW.effective_on < previous.effective_on OR EXISTS (
      SELECT 1 FROM app_private.goal_window(previous.starts_on, previous.stops_on, previous.period,
        previous.repeats, previous.week_start, NEW.effective_on) w WHERE w.window_start <> NEW.effective_on
    ) THEN
      RAISE EXCEPTION 'Goal revision cannot replace past or partial windows' USING ERRCODE = '23514';
    END IF;
  END IF;
  RETURN NEW;
END;
$$;

CREATE FUNCTION app_private.guard_goal_revision()
RETURNS trigger
LANGUAGE plpgsql SET search_path = ''
AS $$
BEGIN
  RAISE EXCEPTION 'Goal revisions are immutable' USING ERRCODE = '55000';
END;
$$;

CREATE TRIGGER goal_revision_order BEFORE INSERT ON app_data.goal_revisions
FOR EACH ROW EXECUTE FUNCTION app_private.reserve_goal_revision();
CREATE TRIGGER goal_revision_immutable BEFORE UPDATE ON app_data.goal_revisions
FOR EACH ROW EXECUTE FUNCTION app_private.guard_goal_revision();

ALTER TABLE app_data.goals ENABLE ROW LEVEL SECURITY;
ALTER TABLE app_data.goals FORCE ROW LEVEL SECURITY;
ALTER TABLE app_data.goal_revisions ENABLE ROW LEVEL SECURITY;
ALTER TABLE app_data.goal_revisions FORCE ROW LEVEL SECURITY;

RESET ROLE;
COMMIT;
