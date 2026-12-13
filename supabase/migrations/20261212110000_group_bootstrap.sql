BEGIN;
GRANT CREATE ON SCHEMA tally_api TO tally_data_owner;
SET LOCAL ROLE tally_data_owner;

CREATE FUNCTION tally_api.my_group_profile_v1()
RETURNS jsonb LANGUAGE sql STABLE SECURITY DEFINER SET search_path = ''
AS $$
  SELECT jsonb_build_object('id', id, 'display_name', display_name)
  FROM app_data.profiles
  WHERE id = app_private.sync_principal() AND deleted_at IS NULL;
$$;
REVOKE ALL ON FUNCTION tally_api.my_group_profile_v1() FROM PUBLIC;
GRANT EXECUTE ON FUNCTION tally_api.my_group_profile_v1() TO authenticated;

CREATE OR REPLACE FUNCTION tally_api.group_list_v1()
RETURNS jsonb
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = ''
AS $$
  SELECT coalesce(
    jsonb_agg(
      jsonb_build_object(
        'id', g.id,
        'name', g.name,
        'tz', g.tz,
        'week_start', g.week_start,
        'access_epoch', g.access_epoch,
        'role', m.role::text,
        'leaderboard_opt_out', m.leaderboard_opt_out,
        'trackers', coalesce((
          SELECT jsonb_agg(jsonb_build_object('id', t.id, 'name', t.name) ORDER BY t.id)
          FROM app_data.trackers t
          WHERE t.group_id = g.id AND t.scope = 'group'
            AND t.archived_at IS NULL AND t.privacy_class = 'normal'
        ), '[]'::jsonb),
        'member_count', (
          SELECT count(*) FROM app_data.memberships m2
          WHERE m2.group_id = g.id AND m2.status = 'active'
        )
      ) ORDER BY g.created_at DESC, g.id
    ),
    '[]'::jsonb
  )
  FROM app_data.memberships m
  JOIN app_data.groups g ON g.id = m.group_id
  JOIN app_data.profiles p ON p.id = m.user_id
  WHERE m.user_id = app_private.sync_principal() AND m.status = 'active' AND p.deleted_at IS NULL;
$$;

CREATE TABLE app_private.group_creation_receipts (
  user_id uuid NOT NULL REFERENCES app_data.profiles(id) ON DELETE CASCADE,
  operation_id uuid NOT NULL,
  group_id uuid NOT NULL,
  PRIMARY KEY (user_id, operation_id)
);
REVOKE ALL ON app_private.group_creation_receipts FROM PUBLIC, authenticated;

CREATE FUNCTION tally_api.group_create_once_v1(p_operation_id uuid, p_name text)
RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = ''
AS $$
DECLARE
  principal uuid := app_private.sync_principal();
  saved_id uuid;
BEGIN
  PERFORM 1 FROM app_data.profiles
    WHERE id = principal AND deleted_at IS NULL FOR UPDATE;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Active profile required' USING ERRCODE = '42501';
  END IF;
  SELECT group_id INTO saved_id FROM app_private.group_creation_receipts
    WHERE user_id = principal AND operation_id = p_operation_id;
  IF NOT FOUND THEN
    saved_id := (tally_api.group_create_v1(p_name)->>'id')::uuid;
    INSERT INTO app_private.group_creation_receipts VALUES (principal, p_operation_id, saved_id);
  END IF;
  RETURN jsonb_build_object('id', saved_id);
END;
$$;
REVOKE ALL ON FUNCTION tally_api.group_create_once_v1(uuid,text) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION tally_api.group_create_once_v1(uuid,text) TO authenticated;

RESET ROLE;
REVOKE CREATE ON SCHEMA tally_api FROM tally_data_owner;
NOTIFY pgrst, 'reload schema';
COMMIT;
