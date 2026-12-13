BEGIN;

-- Database resets can preserve PostgreSQL cluster roles.
DO $$
DECLARE
  role_name text;
BEGIN
  FOREACH role_name IN ARRAY ARRAY[
    'tally_data_owner', 'tally_api_owner', 'tally_profile_writer'
  ]
  LOOP
    IF NOT EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = role_name) THEN
      EXECUTE format('CREATE ROLE %I NOLOGIN NOINHERIT NOBYPASSRLS', role_name);
    ELSIF EXISTS (
      SELECT 1 FROM pg_catalog.pg_roles
      WHERE rolname = role_name
        AND (rolcanlogin OR rolinherit OR rolbypassrls OR rolsuper
          OR rolcreatedb OR rolcreaterole OR rolreplication)
    ) THEN
      RAISE EXCEPTION 'Unexpected privileges on role %', role_name;
    END IF;
  END LOOP;
END;
$$;
GRANT tally_data_owner, tally_api_owner, tally_profile_writer TO CURRENT_USER;

CREATE SCHEMA app_data AUTHORIZATION tally_data_owner;
CREATE SCHEMA app_private AUTHORIZATION tally_data_owner;
CREATE SCHEMA tally_api AUTHORIZATION tally_api_owner;
REVOKE ALL ON SCHEMA app_data, app_private, tally_api
  FROM PUBLIC, anon, authenticated, service_role;
GRANT USAGE ON SCHEMA tally_api TO anon, authenticated;

-- The built-in PUBLIC function grant must be removed globally for each creator
-- role. A schema-specific REVOKE cannot cancel that global default.
ALTER DEFAULT PRIVILEGES FOR ROLE tally_data_owner, tally_api_owner, tally_profile_writer
  REVOKE EXECUTE ON FUNCTIONS FROM PUBLIC;
ALTER DEFAULT PRIVILEGES FOR ROLE tally_data_owner, tally_api_owner, tally_profile_writer
  REVOKE ALL ON TABLES FROM PUBLIC, anon, authenticated, service_role;
REVOKE EXECUTE ON ALL FUNCTIONS IN SCHEMA app_data, app_private, tally_api
  FROM PUBLIC, anon, authenticated, service_role;

SET LOCAL ROLE tally_data_owner;
CREATE FUNCTION app_private.is_timezone_name(timezone_name text)
RETURNS boolean
LANGUAGE sql STABLE STRICT
SET search_path = ''
AS $$
  SELECT EXISTS (
    SELECT 1 FROM pg_catalog.pg_timezone_names AS zone
    WHERE zone.name = $1
  );
$$;
RESET ROLE;

CREATE TABLE app_data.profiles (
  id uuid PRIMARY KEY REFERENCES auth.users (id) ON DELETE CASCADE,
  display_name text NOT NULL CHECK (
    char_length(display_name) BETWEEN 1 AND 100 AND btrim(display_name) <> ''
  ),
  avatar_path text,
  tz text NOT NULL CHECK (app_private.is_timezone_name(tz)),
  unit_system text NOT NULL DEFAULT 'metric' CHECK (unit_system IN ('metric', 'imperial')),
  week_start smallint NOT NULL DEFAULT 1 CHECK (week_start BETWEEN 1 AND 7),
  locale text NOT NULL CHECK (locale IN ('tr', 'en')),
  created_at timestamptz NOT NULL DEFAULT now(),
  deleted_at timestamptz
);

REVOKE ALL ON app_data.profiles FROM PUBLIC, anon, authenticated, service_role;
ALTER TABLE app_data.profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE app_data.profiles FORCE ROW LEVEL SECURITY;
CREATE POLICY profile_read_self ON app_data.profiles
  FOR SELECT TO authenticated, tally_profile_writer
  USING (id = (SELECT auth.uid()) AND deleted_at IS NULL);
CREATE POLICY profile_insert_self ON app_data.profiles
  FOR INSERT TO tally_profile_writer
  WITH CHECK (id = (SELECT auth.uid()) AND deleted_at IS NULL);
CREATE POLICY profile_update_self ON app_data.profiles
  FOR UPDATE TO tally_profile_writer
  USING (id = (SELECT auth.uid()) AND deleted_at IS NULL)
  WITH CHECK (id = (SELECT auth.uid()) AND deleted_at IS NULL);
ALTER TABLE app_data.profiles OWNER TO tally_data_owner;

GRANT USAGE ON SCHEMA app_data, app_private TO tally_profile_writer;
GRANT EXECUTE ON FUNCTION app_private.is_timezone_name(text) TO tally_profile_writer;
DO $$
BEGIN
  -- The parsed policies already reference auth.uid(); their caller needs EXECUTE.
  IF NOT pg_catalog.has_function_privilege('tally_profile_writer', 'auth.uid()', 'EXECUTE')
  THEN
    RAISE EXCEPTION 'The profile writer requires access to the Supabase auth.uid() helper';
  END IF;
END;
$$;
GRANT SELECT (id, display_name, avatar_path, tz, unit_system, week_start, locale),
  INSERT (id, display_name, tz, unit_system, week_start, locale),
  UPDATE (display_name, tz, unit_system, week_start, locale)
  ON app_data.profiles TO tally_profile_writer;

SET LOCAL ROLE tally_data_owner;
CREATE TABLE app_private.app_config (
  platform text NOT NULL CHECK (platform IN ('ios', 'android')),
  channel text NOT NULL CHECK (channel IN ('dev', 'staging', 'prod')),
  version integer NOT NULL DEFAULT 1 CHECK (version > 0),
  protocol_version integer NOT NULL DEFAULT 1 CHECK (protocol_version > 0),
  min_supported_build integer NOT NULL DEFAULT 1 CHECK (min_supported_build > 0),
  max_batch_size integer NOT NULL DEFAULT 50 CHECK (max_batch_size BETWEEN 1 AND 50),
  max_pull_size integer NOT NULL DEFAULT 200 CHECK (max_pull_size BETWEEN 1 AND 200),
  sync_enabled boolean NOT NULL DEFAULT false,
  group_enabled boolean NOT NULL DEFAULT false,
  group_sharing_write_enabled boolean NOT NULL DEFAULT false,
  group_feed_enabled boolean NOT NULL DEFAULT false,
  reactions_enabled boolean NOT NULL DEFAULT false,
  push_delivery_enabled boolean NOT NULL DEFAULT false,
  analytics_collection_enabled boolean NOT NULL DEFAULT false,
  maintenance_mode boolean NOT NULL DEFAULT false,
  PRIMARY KEY (platform, channel)
);
ALTER TABLE app_private.app_config ENABLE ROW LEVEL SECURITY;
ALTER TABLE app_private.app_config FORCE ROW LEVEL SECURITY;
REVOKE ALL ON app_private.app_config FROM PUBLIC, anon, authenticated, service_role;
RESET ROLE;

COMMIT;
