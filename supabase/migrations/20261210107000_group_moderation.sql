BEGIN;
SET LOCAL ROLE tally_data_owner;

CREATE TYPE app_private.report_target_type AS ENUM ('user', 'group', 'feed_event');
CREATE TYPE app_private.report_reason AS ENUM ('harassment', 'spam', 'inappropriate', 'other');
CREATE TYPE app_private.report_status AS ENUM (
  'received', 'triaged', 'in_review', 'resolved', 'dismissed', 'reopened'
);

CREATE TABLE app_private.reports (
  id uuid PRIMARY KEY DEFAULT pg_catalog.gen_random_uuid(),
  reporter_id uuid REFERENCES app_data.profiles (id) ON DELETE SET NULL,
  request_id uuid NOT NULL,
  target_type app_private.report_target_type NOT NULL,
  target_id uuid NOT NULL,
  reason app_private.report_reason NOT NULL,
  status app_private.report_status NOT NULL DEFAULT 'received',
  created_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (reporter_id, request_id)
);
ALTER TABLE app_private.reports ENABLE ROW LEVEL SECURITY;
ALTER TABLE app_private.reports FORCE ROW LEVEL SECURITY;

CREATE FUNCTION app_private.share_active_group(principal uuid, peer uuid)
RETURNS boolean
LANGUAGE sql STABLE SET search_path = ''
AS $$
  SELECT EXISTS (
    SELECT 1 FROM app_data.memberships caller
    JOIN app_data.memberships other ON other.group_id = caller.group_id
    JOIN app_data.profiles p ON p.id = other.user_id
    WHERE caller.user_id = principal AND caller.status = 'active'
      AND other.user_id = peer AND other.status = 'active' AND p.deleted_at IS NULL
  );
$$;

CREATE FUNCTION app_private.set_user_block(peer uuid, enabled boolean)
RETURNS void
LANGUAGE plpgsql SET search_path = ''
AS $$
DECLARE
  principal uuid := auth.uid();
BEGIN
  IF NOT EXISTS (SELECT 1 FROM app_data.profiles WHERE id = principal AND deleted_at IS NULL) THEN
    RAISE EXCEPTION 'Active profile required' USING ERRCODE = '42501';
  END IF;
  IF peer IS NULL OR peer = principal OR enabled IS NULL THEN
    RAISE EXCEPTION 'Invalid block target or action' USING ERRCODE = '22023';
  END IF;
  IF enabled THEN
    IF NOT app_private.share_active_group(principal, peer) THEN
      RAISE EXCEPTION 'Peer is unavailable' USING ERRCODE = '42501';
    END IF;
    INSERT INTO app_data.blocks (blocker_id, blocked_id) VALUES (principal, peer)
    ON CONFLICT (blocker_id, blocked_id) DO NOTHING;
  ELSE
    DELETE FROM app_data.blocks WHERE blocker_id = principal AND blocked_id = peer;
  END IF;
END;
$$;

CREATE FUNCTION app_private.submit_report(
  selected_type app_private.report_target_type,
  selected_target uuid,
  selected_reason app_private.report_reason,
  operation_id uuid
)
RETURNS uuid
LANGUAGE plpgsql SET search_path = ''
AS $$
DECLARE
  principal uuid := auth.uid();
  submitted app_private.reports%ROWTYPE;
BEGIN
  IF NOT EXISTS (SELECT 1 FROM app_data.profiles WHERE id = principal AND deleted_at IS NULL) THEN
    RAISE EXCEPTION 'Active profile required' USING ERRCODE = '42501';
  END IF;
  IF selected_type IS NULL OR selected_target IS NULL OR selected_reason IS NULL OR operation_id IS NULL THEN
    RAISE EXCEPTION 'Incomplete report' USING ERRCODE = '22023';
  END IF;

  SELECT * INTO submitted FROM app_private.reports
    WHERE reporter_id = principal AND request_id = operation_id;
  IF NOT FOUND THEN
    IF selected_type = 'group' THEN
      IF NOT EXISTS (SELECT 1 FROM app_data.memberships
          WHERE user_id = principal AND group_id = selected_target AND status = 'active') THEN
        RAISE EXCEPTION 'Report target is unavailable' USING ERRCODE = '42501';
      END IF;
    ELSIF selected_type = 'user' THEN
      IF selected_target = principal OR NOT app_private.share_active_group(principal, selected_target) THEN
        RAISE EXCEPTION 'Report target is unavailable' USING ERRCODE = '42501';
      END IF;
    ELSE
      RAISE EXCEPTION 'Report target is unavailable' USING ERRCODE = '42501';
    END IF;

    INSERT INTO app_private.reports (reporter_id, request_id, target_type, target_id, reason)
    VALUES (principal, operation_id, selected_type, selected_target, selected_reason)
    ON CONFLICT (reporter_id, request_id) DO NOTHING
    RETURNING * INTO submitted;
    IF NOT FOUND THEN
      SELECT * INTO STRICT submitted FROM app_private.reports
        WHERE reporter_id = principal AND request_id = operation_id;
    END IF;
  END IF;

  IF ROW(submitted.target_type, submitted.target_id, submitted.reason)
      IS DISTINCT FROM ROW(selected_type, selected_target, selected_reason) THEN
    RAISE EXCEPTION 'Report operation ID has already been used' USING ERRCODE = '23505';
  END IF;
  RETURN submitted.id;
END;
$$;

RESET ROLE;
COMMIT;
