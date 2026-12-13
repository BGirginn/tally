BEGIN;
SET LOCAL ROLE tally_data_owner;

CREATE TYPE app_data.tracker_scope AS ENUM ('user', 'group');
CREATE TYPE app_data.metric_kind AS ENUM (
  'number', 'counter', 'duration', 'distance', 'mass',
  'energy', 'boolean', 'category', 'text', 'datetime'
);

CREATE TABLE app_data.metric_units (
  kind app_data.metric_kind PRIMARY KEY,
  unit_code text NOT NULL UNIQUE,
  CHECK (kind IN ('counter', 'duration', 'distance', 'mass', 'energy'))
);
INSERT INTO app_data.metric_units (kind, unit_code)
VALUES ('counter', 'count'), ('duration', 's'), ('distance', 'm'),
       ('mass', 'g'), ('energy', 'kcal');

CREATE TABLE app_data.tracker_templates (
  id uuid NOT NULL,
  revision integer NOT NULL CHECK (revision > 0),
  key text NOT NULL CHECK (key ~ '^[a-z][a-z0-9_]{0,63}$'),
  PRIMARY KEY (id, revision),
  UNIQUE (key, revision)
);

CREATE TABLE app_data.trackers (
  id uuid PRIMARY KEY DEFAULT pg_catalog.gen_random_uuid(),
  scope app_data.tracker_scope NOT NULL,
  owner_user_id uuid REFERENCES app_data.profiles (id) ON DELETE CASCADE,
  group_id uuid,
  template_id uuid,
  template_revision integer,
  name text NOT NULL CHECK (char_length(name) BETWEEN 1 AND 100 AND btrim(name) <> ''),
  privacy_class text NOT NULL DEFAULT 'normal' CHECK (privacy_class IN ('normal', 'sensitive')),
  archived_at timestamptz,
  version integer NOT NULL DEFAULT 1 CHECK (version > 0),
  CHECK (
    (scope = 'user' AND owner_user_id IS NOT NULL AND group_id IS NULL)
    OR (scope = 'group' AND owner_user_id IS NULL AND group_id IS NOT NULL)
  ),
  FOREIGN KEY (template_id, template_revision)
    REFERENCES app_data.tracker_templates (id, revision) MATCH FULL
);

CREATE INDEX trackers_owner_idx ON app_data.trackers (owner_user_id) WHERE scope = 'user';
CREATE INDEX trackers_group_idx ON app_data.trackers (group_id) WHERE scope = 'group';

CREATE TABLE app_data.metrics (
  id uuid PRIMARY KEY DEFAULT pg_catalog.gen_random_uuid(),
  tracker_id uuid NOT NULL REFERENCES app_data.trackers (id) ON DELETE CASCADE,
  key text NOT NULL CHECK (key ~ '^[a-z][a-z0-9_]{0,63}$'),
  kind app_data.metric_kind NOT NULL,
  dimension_key text NOT NULL CHECK (dimension_key ~ '^[a-z][a-z0-9_]{0,63}$'),
  UNIQUE (tracker_id, key),
  UNIQUE (tracker_id, id, kind),
  CHECK (kind = 'number' OR dimension_key = kind::text)
);

CREATE TABLE app_data.metric_revisions (
  tracker_id uuid NOT NULL,
  metric_id uuid NOT NULL,
  revision integer NOT NULL CHECK (revision > 0),
  kind app_data.metric_kind NOT NULL,
  label text NOT NULL CHECK (char_length(label) BETWEEN 1 AND 100 AND btrim(label) <> ''),
  precision smallint NOT NULL DEFAULT 0,
  min_value numeric,
  max_value numeric,
  required boolean NOT NULL DEFAULT false,
  sensitive boolean NOT NULL DEFAULT false,
  PRIMARY KEY (tracker_id, metric_id, revision),
  FOREIGN KEY (tracker_id, metric_id, kind)
    REFERENCES app_data.metrics (tracker_id, id, kind) ON DELETE CASCADE,
  CHECK (
    CASE kind
      WHEN 'number' THEN precision BETWEEN 0 AND 9
      WHEN 'counter' THEN precision = 0
      WHEN 'duration' THEN precision BETWEEN 0 AND 3
      WHEN 'distance' THEN precision BETWEEN 0 AND 9
      WHEN 'mass' THEN precision BETWEEN 0 AND 9
      WHEN 'energy' THEN precision BETWEEN 0 AND 9
      ELSE precision = 0 AND min_value IS NULL AND max_value IS NULL
    END
  ),
  CHECK (
    min_value IS NULL OR (
      abs(min_value) < 1000000000000000000
      AND scale(min_value) <= precision
      AND (kind = 'number' OR min_value >= 0)
    )
  ),
  CHECK (
    max_value IS NULL OR (
      abs(max_value) < 1000000000000000000
      AND scale(max_value) <= precision
      AND (kind = 'number' OR max_value >= 0)
    )
  ),
  CHECK (min_value IS NULL OR max_value IS NULL OR min_value <= max_value)
);

CREATE FUNCTION app_private.reject_metric_definition_update()
RETURNS trigger LANGUAGE plpgsql
SET search_path = ''
AS $$
BEGIN
  RAISE EXCEPTION 'Create a new metric identity or revision for definition changes'
    USING ERRCODE = '55000';
END;
$$;

CREATE TRIGGER metric_revision_no_update
BEFORE UPDATE ON app_data.metric_revisions
FOR EACH ROW EXECUTE FUNCTION app_private.reject_metric_definition_update();

CREATE TRIGGER metric_identity_no_update
BEFORE UPDATE ON app_data.metrics
FOR EACH ROW WHEN (
  ROW(NEW.id, NEW.tracker_id, NEW.key, NEW.kind, NEW.dimension_key)
    IS DISTINCT FROM ROW(OLD.id, OLD.tracker_id, OLD.key, OLD.kind, OLD.dimension_key)
)
EXECUTE FUNCTION app_private.reject_metric_definition_update();

ALTER TABLE app_data.metric_units ENABLE ROW LEVEL SECURITY;
ALTER TABLE app_data.metric_units FORCE ROW LEVEL SECURITY;
ALTER TABLE app_data.tracker_templates ENABLE ROW LEVEL SECURITY;
ALTER TABLE app_data.tracker_templates FORCE ROW LEVEL SECURITY;
ALTER TABLE app_data.trackers ENABLE ROW LEVEL SECURITY;
ALTER TABLE app_data.trackers FORCE ROW LEVEL SECURITY;
ALTER TABLE app_data.metrics ENABLE ROW LEVEL SECURITY;
ALTER TABLE app_data.metrics FORCE ROW LEVEL SECURITY;
ALTER TABLE app_data.metric_revisions ENABLE ROW LEVEL SECURITY;
ALTER TABLE app_data.metric_revisions FORCE ROW LEVEL SECURITY;

RESET ROLE;
COMMIT;
