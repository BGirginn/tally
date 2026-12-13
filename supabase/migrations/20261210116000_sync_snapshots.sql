BEGIN;
SET LOCAL ROLE tally_data_owner;

CREATE TABLE app_private.snapshot_sessions (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL,
  device_id uuid NOT NULL,
  base_seq bigint NOT NULL CHECK (base_seq >= 0),
  expires_at timestamptz NOT NULL,
  item_count bigint NOT NULL DEFAULT 0 CHECK (item_count >= 0),
  FOREIGN KEY (user_id, device_id) REFERENCES app_private.devices (user_id, id) ON DELETE CASCADE,
  UNIQUE (user_id, device_id)
);
CREATE INDEX snapshot_sessions_expiration_idx ON app_private.snapshot_sessions (expires_at);

CREATE TABLE app_private.snapshot_items (
  snapshot_id uuid NOT NULL REFERENCES app_private.snapshot_sessions (id) ON DELETE CASCADE,
  position bigint NOT NULL CHECK (position > 0),
  entity_type app_private.sync_entity_kind NOT NULL,
  entity_id uuid NOT NULL,
  projection jsonb NOT NULL,
  PRIMARY KEY (snapshot_id, position)
);

ALTER TABLE app_private.snapshot_sessions ENABLE ROW LEVEL SECURITY;
ALTER TABLE app_private.snapshot_sessions FORCE ROW LEVEL SECURITY;
ALTER TABLE app_private.snapshot_items ENABLE ROW LEVEL SECURITY;
ALTER TABLE app_private.snapshot_items FORCE ROW LEVEL SECURITY;

CREATE FUNCTION app_private.purge_revoked_device_snapshot()
RETURNS trigger
LANGUAGE plpgsql SET search_path = ''
AS $$
BEGIN
  DELETE FROM app_private.snapshot_sessions s WHERE (s.user_id, s.device_id) = (NEW.user_id, NEW.id);
  RETURN NULL;
END;
$$;

CREATE TRIGGER revoke_device_snapshot
AFTER UPDATE OF revoked_at ON app_private.devices
FOR EACH ROW WHEN (OLD.revoked_at IS NULL AND NEW.revoked_at IS NOT NULL)
EXECUTE FUNCTION app_private.purge_revoked_device_snapshot();

CREATE FUNCTION app_private.start_sync_snapshot(target_device uuid)
RETURNS jsonb
LANGUAGE plpgsql SET search_path = ''
AS $$
DECLARE
  principal uuid := app_private.lock_sync_account();
  head app_private.sync_heads%ROWTYPE;
  snapshot app_private.snapshot_sessions%ROWTYPE;
  items bigint;
BEGIN
  PERFORM app_private.require_sync_device(target_device);
  SELECT * INTO STRICT head FROM app_private.sync_heads h WHERE h.user_id = principal;

  SELECT * INTO snapshot FROM app_private.snapshot_sessions s
  WHERE (s.user_id, s.device_id) = (principal, target_device)
    AND s.expires_at > statement_timestamp() AND s.base_seq >= head.retention_floor;
  IF FOUND THEN
    RETURN jsonb_build_object('snapshot_id', snapshot.id, 'expires_at', snapshot.expires_at);
  END IF;
  DELETE FROM app_private.snapshot_sessions s WHERE (s.user_id, s.device_id) = (principal, target_device);
  INSERT INTO app_private.snapshot_sessions (user_id, device_id, base_seq, expires_at)
  VALUES (principal, target_device, head.high_seq, statement_timestamp() + interval '10 minutes')
  RETURNING * INTO snapshot;

  WITH entities AS (
    SELECT 'tracker'::app_private.sync_entity_kind AS kind, t.id
    FROM app_data.trackers t WHERE t.owner_user_id = principal AND t.scope = 'user'
    UNION ALL
    SELECT 'entry', e.id FROM app_data.entries e WHERE e.user_id = principal AND e.deleted_at IS NULL
    UNION ALL
    SELECT 'goal', g.id FROM app_data.goals g
    JOIN app_data.trackers t ON t.id = g.tracker_id AND t.owner_user_id = principal AND t.scope = 'user'
    WHERE g.archived_at IS NULL
    UNION ALL
    SELECT 'share', s.id FROM app_data.entry_shares s WHERE s.user_id = principal AND s.revoked_at IS NULL
  ), projections AS MATERIALIZED (
    SELECT kind, id, app_private.sync_personal_projection(principal, kind, id) AS value FROM entities
  )
  INSERT INTO app_private.snapshot_items (snapshot_id, position, entity_type, entity_id, projection)
  SELECT snapshot.id, row_number() OVER (ORDER BY kind, id), kind, id, value
  FROM projections WHERE value IS NOT NULL;
  GET DIAGNOSTICS items = ROW_COUNT;

  UPDATE app_private.snapshot_sessions s SET item_count = items WHERE s.id = snapshot.id;
  RETURN jsonb_build_object('snapshot_id', snapshot.id, 'expires_at', snapshot.expires_at);
END;
$$;

CREATE FUNCTION app_private.read_sync_snapshot(
  target_device uuid, target_snapshot uuid, after_item bigint, page_size integer
)
RETURNS jsonb
LANGUAGE plpgsql STABLE SET search_path = ''
AS $$
DECLARE
  principal uuid := app_private.require_sync_device(target_device);
  snapshot app_private.snapshot_sessions%ROWTYPE;
  last_scanned bigint;
  results jsonb;
  more boolean;
BEGIN
  SELECT * INTO snapshot FROM app_private.snapshot_sessions s
  WHERE s.id = target_snapshot AND (s.user_id, s.device_id) = (principal, target_device);
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Snapshot unavailable' USING ERRCODE = 'PT404';
  END IF;
  IF snapshot.expires_at <= statement_timestamp() OR EXISTS (
    SELECT 1 FROM app_private.sync_heads h WHERE h.user_id = principal AND snapshot.base_seq < h.retention_floor
  ) THEN
    RAISE EXCEPTION 'snapshot_expired' USING ERRCODE = 'PT410';
  END IF;
  IF after_item IS NULL OR after_item NOT BETWEEN 0 AND snapshot.item_count
    OR page_size IS NULL OR page_size NOT BETWEEN 1 AND 200 THEN
    RAISE EXCEPTION 'Invalid snapshot page' USING ERRCODE = '22023';
  END IF;

  WITH scanned AS (
    SELECT i.* FROM app_private.snapshot_items i
    WHERE i.snapshot_id = target_snapshot AND i.position > after_item
    ORDER BY i.position LIMIT page_size
  )
  SELECT coalesce(max(position), after_item),
         coalesce(jsonb_agg(projection ORDER BY position) FILTER (WHERE
           entity_type <> 'share' OR projection->'record' = app_private.sync_share_projection(principal, entity_id)->'record'
         ), '[]'::jsonb)
  INTO last_scanned, results FROM scanned;

  more := last_scanned < snapshot.item_count;
  RETURN jsonb_build_object('items', results, 'has_more', more) ||
    CASE WHEN more THEN jsonb_build_object('next_item', last_scanned::text)
         ELSE jsonb_build_object('tail_seq', snapshot.base_seq::text) END;
END;
$$;

CREATE FUNCTION app_private.purge_expired_sync_snapshots(batch_size integer)
RETURNS bigint
LANGUAGE plpgsql SET search_path = ''
AS $$
DECLARE
  deleted_count bigint;
BEGIN
  IF batch_size IS NULL OR batch_size NOT BETWEEN 1 AND 1000 THEN
    RAISE EXCEPTION 'Invalid snapshot cleanup batch size' USING ERRCODE = '22023';
  END IF;
  DELETE FROM app_private.snapshot_sessions s WHERE s.id IN (
    SELECT candidate.id FROM app_private.snapshot_sessions candidate
    WHERE candidate.expires_at <= statement_timestamp()
    ORDER BY candidate.expires_at, candidate.id LIMIT batch_size FOR UPDATE SKIP LOCKED
  );
  GET DIAGNOSTICS deleted_count = ROW_COUNT;
  RETURN deleted_count;
END;
$$;

RESET ROLE;
COMMIT;
