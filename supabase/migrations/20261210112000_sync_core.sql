BEGIN;
SET LOCAL ROLE tally_data_owner;

CREATE TYPE app_private.sync_entity_kind AS ENUM ('tracker', 'entry', 'goal', 'share');
CREATE TYPE app_private.sync_change_kind AS ENUM ('upsert', 'delete', 'scope_change');
CREATE TYPE app_private.sync_receipt_status AS ENUM ('applied', 'conflict', 'rejected');

CREATE TABLE app_private.sync_heads (
  user_id uuid PRIMARY KEY REFERENCES app_data.profiles(id) ON DELETE CASCADE,
  high_seq bigint NOT NULL DEFAULT 0 CHECK (high_seq >= 0),
  retention_floor bigint NOT NULL DEFAULT 0 CHECK (retention_floor BETWEEN 0 AND high_seq)
);

CREATE TABLE app_private.devices (
  user_id uuid NOT NULL REFERENCES app_private.sync_heads(user_id) ON DELETE CASCADE,
  id uuid NOT NULL,
  created_at timestamptz NOT NULL DEFAULT statement_timestamp(),
  revoked_at timestamptz,
  PRIMARY KEY (user_id, id)
);

-- Store only identifiers and revisions. A later reader resolves upsert
-- projections under current permissions, and never replays a raw group value.
CREATE TABLE app_private.sync_changes (
  user_id uuid NOT NULL REFERENCES app_private.sync_heads(user_id) ON DELETE CASCADE,
  seq bigint NOT NULL CHECK (seq > 0),
  kind app_private.sync_change_kind NOT NULL,
  entity_type app_private.sync_entity_kind,
  entity_id uuid,
  revision bigint CHECK (revision > 0),
  group_id uuid,
  epoch bigint CHECK (epoch > 0),
  revoked boolean,
  created_at timestamptz NOT NULL DEFAULT statement_timestamp(),
  PRIMARY KEY (user_id, seq),
  CHECK (
    (kind IN ('upsert', 'delete') AND num_nonnulls(entity_type, entity_id, revision) = 3
      AND num_nonnulls(group_id, epoch, revoked) = 0)
    OR (kind = 'scope_change' AND num_nonnulls(group_id, epoch, revoked) = 3
      AND num_nonnulls(entity_type, entity_id, revision) = 0)
  )
);

CREATE TABLE app_private.sync_receipts (
  user_id uuid NOT NULL REFERENCES app_private.sync_heads(user_id) ON DELETE CASCADE,
  mutation_id uuid NOT NULL,
  request_hash bytea NOT NULL CHECK (octet_length(request_hash) = 32),
  status app_private.sync_receipt_status NOT NULL,
  entity_id uuid NOT NULL,
  revision bigint CHECK (revision >= 0),
  code text,
  created_at timestamptz NOT NULL DEFAULT statement_timestamp(),
  PRIMARY KEY (user_id, mutation_id),
  CHECK (
    CASE status
      WHEN 'applied' THEN revision IS NOT NULL AND revision > 0 AND code IS NULL
      WHEN 'conflict' THEN revision IS NOT NULL AND code IS NOT DISTINCT FROM 'version_conflict'
      WHEN 'rejected' THEN revision IS NULL AND code IS NOT NULL AND code IN (
        'validation_failed', 'not_found', 'scope_revoked', 'permission_denied',
        'sharing_forbidden', 'time_out_of_range', 'definition_changed'
      )
    END
  )
);

ALTER TABLE app_private.sync_heads ENABLE ROW LEVEL SECURITY;
ALTER TABLE app_private.sync_heads FORCE ROW LEVEL SECURITY;
ALTER TABLE app_private.devices ENABLE ROW LEVEL SECURITY;
ALTER TABLE app_private.devices FORCE ROW LEVEL SECURITY;
ALTER TABLE app_private.sync_changes ENABLE ROW LEVEL SECURITY;
ALTER TABLE app_private.sync_changes FORCE ROW LEVEL SECURITY;
ALTER TABLE app_private.sync_receipts ENABLE ROW LEVEL SECURITY;
ALTER TABLE app_private.sync_receipts FORCE ROW LEVEL SECURITY;

CREATE FUNCTION app_private.lock_sync_account()
RETURNS uuid
LANGUAGE plpgsql SET search_path = ''
AS $$
DECLARE
  principal uuid := auth.uid();
BEGIN
  PERFORM 1 FROM app_data.profiles p WHERE p.id = principal AND p.deleted_at IS NULL FOR SHARE;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Active account required' USING ERRCODE = '42501';
  END IF;

  INSERT INTO app_private.sync_heads (user_id) VALUES (principal) ON CONFLICT DO NOTHING;
  PERFORM 1 FROM app_private.sync_heads h WHERE h.user_id = principal FOR UPDATE;
  RETURN principal;
END;
$$;

CREATE FUNCTION app_private.register_sync_device(device_id uuid)
RETURNS void
LANGUAGE plpgsql SET search_path = ''
AS $$
DECLARE
  principal uuid := app_private.lock_sync_account();
BEGIN
  IF device_id IS NULL THEN
    RAISE EXCEPTION 'Device identifier required' USING ERRCODE = '22023';
  END IF;

  INSERT INTO app_private.devices (user_id, id) VALUES (principal, device_id) ON CONFLICT DO NOTHING;
  IF EXISTS (
    SELECT 1 FROM app_private.devices d WHERE (d.user_id, d.id) = (principal, device_id)
      AND d.revoked_at IS NOT NULL
  ) THEN
    RAISE EXCEPTION 'Device is revoked' USING ERRCODE = '42501';
  END IF;
END;
$$;

CREATE FUNCTION app_private.revoke_sync_device(device_id uuid)
RETURNS void
LANGUAGE plpgsql SET search_path = ''
AS $$
DECLARE
  principal uuid := app_private.lock_sync_account();
BEGIN
  UPDATE app_private.devices d SET revoked_at = clock_timestamp()
  WHERE (d.user_id, d.id) = (principal, device_id) AND d.revoked_at IS NULL;
END;
$$;

CREATE FUNCTION app_private.require_sync_device(device_id uuid)
RETURNS uuid
LANGUAGE plpgsql STABLE SET search_path = ''
AS $$
DECLARE
  principal uuid := auth.uid();
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM app_private.devices d JOIN app_data.profiles p ON p.id = d.user_id
    WHERE (d.user_id, d.id) = (principal, device_id) AND d.revoked_at IS NULL AND p.deleted_at IS NULL
  ) THEN
    RAISE EXCEPTION 'Active device required' USING ERRCODE = '42501';
  END IF;
  RETURN principal;
END;
$$;

-- JSONB already canonicalizes object order. Normalize numeric spellings
-- recursively without changing decimals carried as strings or array order.
CREATE FUNCTION app_private.canonical_sync_json(body jsonb)
RETURNS jsonb
LANGUAGE sql IMMUTABLE STRICT SET search_path = ''
AS $$
  SELECT CASE jsonb_typeof(body)
    WHEN 'number' THEN to_jsonb(trim_scale(body::numeric))
    WHEN 'object' THEN coalesce(
      (SELECT jsonb_object_agg(e.key, app_private.canonical_sync_json(e.value)) FROM jsonb_each(body) e),
      '{}'::jsonb)
    WHEN 'array' THEN coalesce(
      (SELECT jsonb_agg(app_private.canonical_sync_json(e.value) ORDER BY e.position)
       FROM jsonb_array_elements(body) WITH ORDINALITY e(value, position)), '[]'::jsonb)
    ELSE body END;
$$;

CREATE FUNCTION app_private.sync_request_hash(body jsonb)
RETURNS bytea
LANGUAGE plpgsql IMMUTABLE SET search_path = ''
AS $$
BEGIN
  IF jsonb_typeof(body) IS DISTINCT FROM 'object' OR octet_length(body::text) > 262144 THEN
    RAISE EXCEPTION 'Invalid mutation body' USING ERRCODE = '22023';
  END IF;
  RETURN sha256(convert_to(app_private.canonical_sync_json(body)::text, 'UTF8'));
END;
$$;

CREATE FUNCTION app_private.sync_mutation_receipt(device_id uuid, operation_id uuid, request_body jsonb)
RETURNS jsonb
LANGUAGE plpgsql SET search_path = ''
AS $$
DECLARE
  principal uuid := app_private.lock_sync_account();
  receipt app_private.sync_receipts%ROWTYPE;
  payload_hash bytea;
BEGIN
  PERFORM app_private.require_sync_device(device_id);
  payload_hash := app_private.sync_request_hash(request_body);
  IF operation_id IS NULL THEN
    RAISE EXCEPTION 'Mutation identifier required' USING ERRCODE = '22023';
  END IF;

  SELECT * INTO receipt FROM app_private.sync_receipts r
  WHERE (r.user_id, r.mutation_id) = (principal, operation_id);
  IF NOT FOUND THEN
    RETURN NULL;
  END IF;
  IF receipt.request_hash <> payload_hash THEN
    RETURN jsonb_build_object('status', 'rejected', 'mutation_id', operation_id,
      'entity_id', receipt.entity_id, 'code', 'idempotency_mismatch');
  END IF;

  RETURN jsonb_build_object(
    'status', receipt.status, 'mutation_id', operation_id, 'entity_id', receipt.entity_id
  ) ||
  CASE receipt.status
    WHEN 'applied' THEN jsonb_build_object('revision', receipt.revision::text)
    WHEN 'conflict' THEN jsonb_build_object('current_revision', receipt.revision::text, 'code', receipt.code)
    WHEN 'rejected' THEN jsonb_build_object('code', receipt.code)
  END;
END;
$$;

CREATE FUNCTION app_private.record_sync_receipt(
  device_id uuid, operation_id uuid, request_body jsonb, result app_private.sync_receipt_status,
  target_id uuid, result_revision bigint, result_code text
)
RETURNS void
LANGUAGE plpgsql SET search_path = ''
AS $$
DECLARE
  principal uuid := app_private.lock_sync_account();
BEGIN
  PERFORM app_private.require_sync_device(device_id);
  INSERT INTO app_private.sync_receipts (user_id, mutation_id, request_hash, status, entity_id, revision, code)
  VALUES (principal, operation_id, app_private.sync_request_hash(request_body), result, target_id, result_revision, result_code);
END;
$$;

CREATE FUNCTION app_private.append_sync_entity_change(
  target_type app_private.sync_entity_kind, target_id uuid,
  event_kind app_private.sync_change_kind, target_revision bigint
)
RETURNS bigint
LANGUAGE plpgsql SET search_path = ''
AS $$
DECLARE
  principal uuid := app_private.lock_sync_account();
  position bigint;
BEGIN
  UPDATE app_private.sync_heads SET high_seq = high_seq + 1 WHERE user_id = principal
  RETURNING high_seq INTO position;
  INSERT INTO app_private.sync_changes (user_id, seq, kind, entity_type, entity_id, revision)
  VALUES (principal, position, event_kind, target_type, target_id, target_revision);
  RETURN position;
END;
$$;

CREATE FUNCTION app_private.read_sync_change_page(device_id uuid, after_seq bigint, page_size integer)
RETURNS jsonb
LANGUAGE plpgsql STABLE SET search_path = ''
AS $$
DECLARE
  principal uuid := app_private.require_sync_device(device_id);
  head app_private.sync_heads%ROWTYPE;
BEGIN
  IF after_seq IS NULL OR after_seq < 0 OR page_size IS NULL OR page_size NOT BETWEEN 1 AND 200 THEN
    RAISE EXCEPTION 'Invalid synchronization page' USING ERRCODE = '22023';
  END IF;

  SELECT * INTO STRICT head FROM app_private.sync_heads h WHERE h.user_id = principal;
  IF after_seq < head.retention_floor THEN
    RAISE EXCEPTION 'cursor_expired' USING ERRCODE = 'PT410';
  END IF;
  IF after_seq > head.high_seq THEN
    RAISE EXCEPTION 'Invalid synchronization position' USING ERRCODE = '22023';
  END IF;

  RETURN (
    SELECT jsonb_build_object(
      'next_seq', coalesce(max(c.seq), after_seq)::text,
      'high_seq', head.high_seq::text,
      'changes', coalesce(jsonb_agg(
        CASE WHEN c.kind = 'scope_change' THEN jsonb_build_object(
          'kind', c.kind, 'seq', c.seq::text, 'group_id', c.group_id, 'epoch', c.epoch::text, 'revoked', c.revoked
        ) ELSE jsonb_build_object(
          'kind', c.kind, 'seq', c.seq::text, 'entity_type', c.entity_type,
          'entity_id', c.entity_id, 'revision', c.revision::text
        ) END ORDER BY c.seq
      ), '[]'::jsonb)
    )
    FROM (
      SELECT * FROM app_private.sync_changes ch
      WHERE ch.user_id = principal AND ch.seq > after_seq AND ch.seq <= head.high_seq
      ORDER BY ch.seq LIMIT page_size
    ) c
  );
END;
$$;

RESET ROLE;
COMMIT;
