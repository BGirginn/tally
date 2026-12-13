BEGIN;
SET LOCAL ROLE tally_data_owner;

CREATE FUNCTION app_private.valid_category_options(options text[])
RETURNS boolean
LANGUAGE sql IMMUTABLE STRICT
SET search_path = ''
AS $$
  SELECT count(*) > 0 AND count(*) = count(DISTINCT option_key)
    AND bool_and(char_length(option_key) BETWEEN 1 AND 100)
  FROM pg_catalog.unnest(options) AS option_key;
$$;

ALTER TABLE app_data.metric_revisions
  ADD COLUMN tracker_version integer NOT NULL DEFAULT 1 CHECK (tracker_version > 0),
  ADD COLUMN category_options text[],
  ADD CHECK (
    CASE WHEN kind = 'category' THEN
      category_options IS NOT NULL AND app_private.valid_category_options(category_options)
    ELSE category_options IS NULL END
  );

CREATE INDEX metric_revisions_tracker_version_idx
  ON app_data.metric_revisions (tracker_id, metric_id, tracker_version DESC, revision DESC);

ALTER TABLE app_data.trackers
  ADD UNIQUE (id, owner_user_id),
  ADD COLUMN sealed_through_version integer NOT NULL DEFAULT 0
    CHECK (sealed_through_version BETWEEN 0 AND version);

CREATE TABLE app_private.entity_graveyard (
  user_id uuid NOT NULL REFERENCES app_data.profiles (id) ON DELETE CASCADE,
  entity_kind text NOT NULL CHECK (entity_kind = 'entry'),
  entity_id uuid NOT NULL,
  PRIMARY KEY (user_id, entity_kind, entity_id)
);

CREATE TYPE app_data.entry_source AS ENUM ('manual', 'timer', 'import_csv', 'device', 'external');

CREATE TABLE app_data.entries (
  user_id uuid NOT NULL,
  id uuid NOT NULL,
  tracker_id uuid NOT NULL,
  tracker_version integer NOT NULL DEFAULT 1 CHECK (tracker_version > 0),
  revision bigint NOT NULL DEFAULT 1 CHECK (revision > 0),
  occurred_at timestamptz NOT NULL CHECK (isfinite(occurred_at)),
  tz text NOT NULL CHECK (app_private.is_timezone_name(tz)),
  utc_offset_minutes integer NOT NULL CHECK (utc_offset_minutes BETWEEN -840 AND 840),
  local_date date NOT NULL CHECK (
    local_date = ((occurred_at AT TIME ZONE 'UTC') + make_interval(mins => utc_offset_minutes))::date
  ),
  source app_data.entry_source NOT NULL DEFAULT 'manual',
  trust smallint NOT NULL DEFAULT 1 CHECK (
    trust = 1 OR (source = 'timer' AND trust = 2)
      OR (source IN ('device', 'external') AND trust IN (3, 4))
  ),
  external_id text CHECK (external_id IS NULL OR source IN ('device', 'external')),
  note text CHECK (char_length(note) <= 1000),
  edited_at timestamptz,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  deleted_at timestamptz,
  -- Internal revision serializes aggregate checks across edits to child rows.
  children_version bigint NOT NULL DEFAULT 0,
  PRIMARY KEY (user_id, id),
  UNIQUE (user_id, id, tracker_id),
  FOREIGN KEY (tracker_id, user_id) REFERENCES app_data.trackers (id, owner_user_id) ON DELETE CASCADE
);

CREATE UNIQUE INDEX entries_provider_unique
  ON app_data.entries (user_id, source, external_id) WHERE external_id IS NOT NULL;
CREATE INDEX entries_tracker_day_idx
  ON app_data.entries (user_id, tracker_id, local_date, occurred_at, id) WHERE deleted_at IS NULL;
CREATE TABLE app_data.entry_values (
  user_id uuid NOT NULL,
  entry_id uuid NOT NULL,
  tracker_id uuid NOT NULL,
  metric_id uuid NOT NULL,
  metric_revision integer NOT NULL,
  kind app_data.metric_kind NOT NULL,
  value_num numeric,
  value_bool boolean,
  value_text text,
  value_at timestamptz,
  PRIMARY KEY (user_id, entry_id, metric_id),
  FOREIGN KEY (user_id, entry_id, tracker_id)
    REFERENCES app_data.entries (user_id, id, tracker_id) ON DELETE CASCADE,
  FOREIGN KEY (tracker_id, metric_id, metric_revision)
    REFERENCES app_data.metric_revisions (tracker_id, metric_id, revision),
  CHECK (num_nonnulls(value_num, value_bool, value_text, value_at) = 1),
  CHECK (
    CASE kind
      WHEN 'boolean' THEN value_bool IS NOT NULL
      WHEN 'category' THEN value_text IS NOT NULL AND char_length(value_text) BETWEEN 1 AND 100
      WHEN 'text' THEN value_text IS NOT NULL AND char_length(value_text) <= 1000
      WHEN 'datetime' THEN value_at IS NOT NULL AND isfinite(value_at)
      ELSE value_num IS NOT NULL AND abs(value_num) < 1000000000000000000
        AND (kind = 'number' OR value_num >= 0)
    END
  )
);

CREATE TABLE app_data.timer_segments (
  user_id uuid NOT NULL,
  entry_id uuid NOT NULL,
  ordinal integer NOT NULL CHECK (ordinal BETWEEN 0 AND 99),
  started_at timestamptz NOT NULL CHECK (isfinite(started_at)),
  ended_at timestamptz NOT NULL CHECK (isfinite(ended_at) AND ended_at > started_at),
  elapsed_ms integer NOT NULL CHECK (elapsed_ms BETWEEN 1 AND 86400000),
  PRIMARY KEY (user_id, entry_id, ordinal),
  FOREIGN KEY (user_id, entry_id) REFERENCES app_data.entries (user_id, id) ON DELETE CASCADE
);

CREATE FUNCTION app_private.lock_metric_publication()
RETURNS trigger
LANGUAGE plpgsql SET search_path = ''
AS $$
DECLARE
  current_version integer;
  sealed_version integer;
BEGIN
  -- A row write serializes publication with entry creation under repeatable read.
  UPDATE app_data.trackers AS t
  SET sealed_through_version = t.sealed_through_version
  WHERE id = NEW.tracker_id
  RETURNING t.version, t.sealed_through_version INTO current_version, sealed_version;

  IF NEW.tracker_version IS DISTINCT FROM current_version
      OR NEW.tracker_version <= sealed_version THEN
    RAISE EXCEPTION 'Publish the metric in a new tracker version'
      USING ERRCODE = '23514';
  END IF;
  IF EXISTS (
    SELECT 1 FROM app_data.metric_revisions
    WHERE tracker_id = NEW.tracker_id AND metric_id = NEW.metric_id
      AND revision >= NEW.revision
  ) THEN
    RAISE EXCEPTION 'Metric revision numbers must increase' USING ERRCODE = '23514';
  END IF;
  RETURN NEW;
END;
$$;

CREATE TRIGGER metric_publication_guard
BEFORE INSERT ON app_data.metric_revisions
FOR EACH ROW EXECUTE FUNCTION app_private.lock_metric_publication();

CREATE FUNCTION app_private.guard_tracker_version()
RETURNS trigger
LANGUAGE plpgsql SET search_path = ''
AS $$
BEGIN
  IF NEW.version < OLD.version OR NEW.sealed_through_version < OLD.sealed_through_version THEN
    RAISE EXCEPTION 'Tracker versions cannot regress' USING ERRCODE = '55000';
  END IF;
  RETURN NEW;
END;
$$;

CREATE TRIGGER tracker_version_guard
BEFORE UPDATE OF version, sealed_through_version ON app_data.trackers
FOR EACH ROW EXECUTE FUNCTION app_private.guard_tracker_version();

CREATE FUNCTION app_private.guard_entry_identity()
RETURNS trigger
LANGUAGE plpgsql SET search_path = ''
AS $$
BEGIN
  IF TG_OP = 'INSERT' THEN
    INSERT INTO app_private.entity_graveyard (user_id, entity_kind, entity_id)
    VALUES (NEW.user_id, 'entry', NEW.id);

    -- The bounded tracker CHECK rejects future schema versions.
    UPDATE app_data.trackers AS t
    SET sealed_through_version = greatest(t.sealed_through_version, NEW.tracker_version)
    WHERE id = NEW.tracker_id AND owner_user_id = NEW.user_id;
  ELSIF ROW(OLD.user_id, OLD.id, OLD.tracker_id, OLD.tracker_version)
    IS DISTINCT FROM ROW(NEW.user_id, NEW.id, NEW.tracker_id, NEW.tracker_version) THEN
    RAISE EXCEPTION 'Entry identity and tracker version are immutable' USING ERRCODE = '55000';
  ELSIF OLD.deleted_at IS NOT NULL AND NEW.deleted_at IS DISTINCT FROM OLD.deleted_at THEN
    RAISE EXCEPTION 'The entry is already deleted' USING ERRCODE = '55000';
  END IF;
  RETURN NEW;
END;
$$;

CREATE TRIGGER entry_identity_guard
BEFORE INSERT OR UPDATE ON app_data.entries
FOR EACH ROW EXECUTE FUNCTION app_private.guard_entry_identity();

CREATE FUNCTION app_private.validate_entry_value()
RETURNS trigger
LANGUAGE plpgsql SET search_path = ''
AS $$
DECLARE
  definition app_data.metric_revisions%ROWTYPE;
BEGIN
  SELECT r.* INTO definition FROM app_data.metric_revisions AS r
  JOIN app_data.entries AS e ON e.user_id = NEW.user_id AND e.id = NEW.entry_id
    AND e.tracker_id = r.tracker_id
  WHERE r.tracker_id = NEW.tracker_id AND r.metric_id = NEW.metric_id
    AND r.tracker_version <= e.tracker_version
  ORDER BY r.tracker_version DESC, r.revision DESC
  LIMIT 1;
  IF NOT FOUND OR definition.kind IS DISTINCT FROM NEW.kind
      OR definition.revision IS DISTINCT FROM NEW.metric_revision THEN
    RAISE EXCEPTION 'Metric revision is outside the entry schema' USING ERRCODE = '23503';
  END IF;
  IF NEW.value_num IS NOT NULL AND (
    scale(NEW.value_num) > definition.precision
    OR NEW.value_num < definition.min_value OR NEW.value_num > definition.max_value
  ) THEN
    RAISE EXCEPTION 'The numeric value exceeds the metric bounds or precision'
      USING ERRCODE = '23514';
  END IF;
  IF NEW.kind = 'category' AND NOT (NEW.value_text = ANY (definition.category_options)) THEN
    RAISE EXCEPTION 'Unknown category option' USING ERRCODE = '23514';
  END IF;
  RETURN NEW;
END;
$$;

CREATE TRIGGER entry_value_definition
BEFORE INSERT OR UPDATE ON app_data.entry_values
FOR EACH ROW EXECUTE FUNCTION app_private.validate_entry_value();

CREATE FUNCTION app_private.guard_entry_child()
RETURNS trigger
LANGUAGE plpgsql SET search_path = ''
AS $$
DECLARE
  owner_id uuid;
  parent_id uuid;
BEGIN
  IF TG_OP = 'DELETE' THEN
    owner_id := OLD.user_id;
    parent_id := OLD.entry_id;
  ELSE
    owner_id := NEW.user_id;
    parent_id := NEW.entry_id;
    IF TG_OP = 'UPDATE' AND ROW(OLD.user_id, OLD.entry_id)
         IS DISTINCT FROM ROW(NEW.user_id, NEW.entry_id) THEN
      RAISE EXCEPTION 'Move entry children with a delete and insert' USING ERRCODE = '55000';
    END IF;
  END IF;
  UPDATE app_data.entries SET children_version = children_version + 1
  WHERE user_id = owner_id AND id = parent_id;
  IF TG_OP = 'DELETE' THEN
    RETURN OLD;
  END IF;
  RETURN NEW;
END;
$$;

CREATE TRIGGER entry_value_parent_guard
BEFORE INSERT OR UPDATE OR DELETE ON app_data.entry_values
FOR EACH ROW EXECUTE FUNCTION app_private.guard_entry_child();

CREATE TRIGGER timer_segment_parent_guard
BEFORE INSERT OR UPDATE OR DELETE ON app_data.timer_segments
FOR EACH ROW EXECUTE FUNCTION app_private.guard_entry_child();

CREATE FUNCTION app_private.check_entry_payload()
RETURNS trigger
LANGUAGE plpgsql SET search_path = ''
AS $$
DECLARE
  entry app_data.entries%ROWTYPE;
  owner_id uuid;
  parent_id uuid;
BEGIN
  IF TG_TABLE_NAME = 'entries' THEN
    owner_id := NEW.user_id;
    parent_id := NEW.id;
  ELSIF TG_OP = 'DELETE' THEN
    owner_id := OLD.user_id;
    parent_id := OLD.entry_id;
  ELSE
    owner_id := NEW.user_id;
    parent_id := NEW.entry_id;
  END IF;

  SELECT * INTO entry FROM app_data.entries WHERE user_id = owner_id AND id = parent_id;
  IF NOT FOUND OR entry.deleted_at IS NOT NULL THEN
    RETURN NULL;
  END IF;
  IF (SELECT count(*) FROM app_data.entry_values WHERE user_id = owner_id AND entry_id = parent_id)
      NOT BETWEEN 1 AND 16 THEN
    RAISE EXCEPTION 'An entry must contain 1 to 16 values' USING ERRCODE = '23514';
  END IF;
  IF EXISTS (
    SELECT 1 FROM (
      SELECT DISTINCT ON (metric_id) metric_id, required
      FROM app_data.metric_revisions
      WHERE tracker_id = entry.tracker_id AND tracker_version <= entry.tracker_version
      ORDER BY metric_id, tracker_version DESC, revision DESC
    ) AS effective
    WHERE effective.required AND NOT EXISTS (
      SELECT 1 FROM app_data.entry_values
      WHERE user_id = owner_id AND entry_id = parent_id AND metric_id = effective.metric_id
    )
  ) THEN
    RAISE EXCEPTION 'Missing required entry value' USING ERRCODE = '23514';
  END IF;

  IF (entry.source = 'timer') <> EXISTS (
    SELECT 1 FROM app_data.timer_segments WHERE user_id = owner_id AND entry_id = parent_id
  ) THEN
    RAISE EXCEPTION 'Timer segments must match the entry source' USING ERRCODE = '23514';
  END IF;
  IF EXISTS (
    SELECT 1 FROM (
      SELECT ordinal, started_at,
             row_number() OVER ordered - 1 AS expected_ordinal,
             lag(ended_at) OVER ordered AS previous_end
      FROM app_data.timer_segments WHERE user_id = owner_id AND entry_id = parent_id
      WINDOW ordered AS (ORDER BY ordinal)
    ) AS segment
    WHERE ordinal <> expected_ordinal OR started_at < previous_end
  ) THEN
    RAISE EXCEPTION 'Timer segments must be contiguous by ordinal and cannot overlap'
      USING ERRCODE = '23514';
  END IF;
  RETURN NULL;
END;
$$;

CREATE CONSTRAINT TRIGGER entry_payload_check
AFTER INSERT OR UPDATE OF source, deleted_at ON app_data.entries
DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION app_private.check_entry_payload();

CREATE CONSTRAINT TRIGGER entry_value_payload_check
AFTER INSERT OR UPDATE OR DELETE ON app_data.entry_values
DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION app_private.check_entry_payload();

CREATE CONSTRAINT TRIGGER timer_segment_payload_check
AFTER INSERT OR UPDATE OR DELETE ON app_data.timer_segments
DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION app_private.check_entry_payload();

ALTER TABLE app_data.entries ENABLE ROW LEVEL SECURITY;
ALTER TABLE app_data.entries FORCE ROW LEVEL SECURITY;
ALTER TABLE app_data.entry_values ENABLE ROW LEVEL SECURITY;
ALTER TABLE app_data.entry_values FORCE ROW LEVEL SECURITY;
ALTER TABLE app_data.timer_segments ENABLE ROW LEVEL SECURITY;
ALTER TABLE app_data.timer_segments FORCE ROW LEVEL SECURITY;
ALTER TABLE app_private.entity_graveyard ENABLE ROW LEVEL SECURITY;
ALTER TABLE app_private.entity_graveyard FORCE ROW LEVEL SECURITY;

RESET ROLE;
COMMIT;
