BEGIN;

CREATE EXTENSION IF NOT EXISTS pgcrypto WITH SCHEMA extensions;
GRANT USAGE ON SCHEMA extensions TO tally_data_owner;
GRANT EXECUTE ON FUNCTION extensions.hmac(bytea, bytea, text), extensions.gen_random_bytes(integer)
  TO tally_data_owner;

SET LOCAL ROLE tally_data_owner;

CREATE TABLE app_private.sync_cursor_keys (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  secret bytea NOT NULL CHECK (octet_length(secret) = 32),
  verify_until timestamptz
);
CREATE UNIQUE INDEX sync_cursor_one_signing_key ON app_private.sync_cursor_keys ((true))
  WHERE verify_until IS NULL;
INSERT INTO app_private.sync_cursor_keys (secret) VALUES (extensions.gen_random_bytes(32));

ALTER TABLE app_private.sync_cursor_keys ENABLE ROW LEVEL SECURITY;
ALTER TABLE app_private.sync_cursor_keys FORCE ROW LEVEL SECURITY;

CREATE FUNCTION app_private.rotate_sync_cursor_key()
RETURNS void
LANGUAGE plpgsql SET search_path = ''
AS $$
BEGIN
  LOCK TABLE app_private.sync_cursor_keys IN SHARE ROW EXCLUSIVE MODE;
  DELETE FROM app_private.sync_cursor_keys WHERE verify_until <= statement_timestamp();
  UPDATE app_private.sync_cursor_keys SET verify_until = statement_timestamp() + interval '2160 hours'
  WHERE verify_until IS NULL;
  INSERT INTO app_private.sync_cursor_keys (secret) VALUES (extensions.gen_random_bytes(32));
END;
$$;

CREATE FUNCTION app_private.sync_cursor_mac(
  contents text, principal uuid, device_id uuid, secret bytea
)
RETURNS bytea
LANGUAGE sql IMMUTABLE STRICT SET search_path = ''
AS $$
  SELECT extensions.hmac(
    convert_to(concat('tally.sync.cursor.', contents, '.', principal, '.', device_id), 'UTF8'),
    secret, 'sha256'
  );
$$;

CREATE FUNCTION app_private.sign_sync_cursor(
  device_id uuid, purpose text, cursor_position bigint, snapshot_id uuid, expires_at timestamptz
)
RETURNS text
LANGUAGE plpgsql STABLE SET search_path = ''
AS $$
DECLARE
  principal uuid := app_private.require_sync_device(device_id);
  signing_key app_private.sync_cursor_keys%ROWTYPE;
  contents text;
BEGIN
  IF purpose IS NULL OR purpose NOT IN ('pull', 'snapshot') OR cursor_position IS NULL OR cursor_position < 0
    OR (purpose = 'snapshot') <> (snapshot_id IS NOT NULL)
    OR expires_at IS NULL OR NOT isfinite(expires_at) OR expires_at <= timestamptz '1970-01-01T00:00:00Z'
    OR expires_at > statement_timestamp() + interval '2160 hours' THEN
    RAISE EXCEPTION 'Invalid synchronization cursor scope' USING ERRCODE = '22023';
  END IF;

  SELECT * INTO STRICT signing_key FROM app_private.sync_cursor_keys WHERE verify_until IS NULL;
  contents := concat_ws('.', '1', signing_key.id, purpose, cursor_position,
    floor(extract(epoch FROM expires_at))::bigint, coalesce(snapshot_id::text, '-'));
  RETURN contents || '.' || encode(app_private.sync_cursor_mac(contents, principal, device_id, signing_key.secret), 'hex');
END;
$$;

CREATE FUNCTION app_private.verify_sync_cursor(
  device_id uuid, cursor_value text, purpose text, snapshot_id uuid
)
RETURNS bigint
LANGUAGE plpgsql STABLE SET search_path = ''
AS $$
DECLARE
  principal uuid := app_private.require_sync_device(device_id);
  pieces text[];
  verification_key app_private.sync_cursor_keys%ROWTYPE;
  expected_tag bytea;
  received_tag bytea;
  difference integer := 0;
BEGIN
  IF cursor_value IS NULL OR octet_length(cursor_value) > 256 THEN
    RAISE EXCEPTION 'Invalid synchronization cursor' USING ERRCODE = '22023';
  END IF;
  pieces := regexp_match(cursor_value,
    '^1[.]([0-9a-f-]{36})[.](pull|snapshot)[.](0|[1-9][0-9]{0,18})[.]([1-9][0-9]{0,11})[.](-|[0-9a-f-]{36})[.]([0-9a-f]{64})$');
  IF pieces IS NULL OR pieces[2] IS DISTINCT FROM purpose
    OR pieces[5] <> coalesce(snapshot_id::text, '-') THEN
    RAISE EXCEPTION 'Invalid synchronization cursor' USING ERRCODE = '22023';
  END IF;
  SELECT * INTO verification_key FROM app_private.sync_cursor_keys
  WHERE id = pieces[1]::uuid;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Synchronization cursor expired' USING ERRCODE = 'PT410';
  END IF;

  expected_tag := app_private.sync_cursor_mac(
    left(cursor_value, length(cursor_value) - 65), principal, device_id, verification_key.secret);
  received_tag := decode(pieces[6], 'hex');
  -- Visit every byte regardless of the first difference.
  FOR index IN 0..31 LOOP
    difference := difference | (get_byte(expected_tag, index) # get_byte(received_tag, index));
  END LOOP;
  IF difference <> 0 THEN
    RAISE EXCEPTION 'Invalid synchronization cursor' USING ERRCODE = '22023';
  END IF;

  IF pieces[4]::bigint <= extract(epoch FROM statement_timestamp())
    OR verification_key.verify_until <= statement_timestamp() THEN
    RAISE EXCEPTION 'Synchronization cursor expired' USING ERRCODE = 'PT410';
  END IF;
  RETURN pieces[3]::bigint;
EXCEPTION
  WHEN invalid_text_representation OR numeric_value_out_of_range THEN
    RAISE EXCEPTION 'Invalid synchronization cursor' USING ERRCODE = '22023';
END;
$$;

CREATE FUNCTION app_private.pull_sync_page(device_id uuid, cursor_value text, page_size integer DEFAULT 100)
RETURNS jsonb
LANGUAGE plpgsql STABLE SET search_path = ''
AS $$
DECLARE
  after_seq bigint := app_private.verify_sync_cursor(device_id, cursor_value, 'pull', NULL);
  page jsonb := app_private.read_sync_projection_page(device_id, after_seq, page_size);
  next_seq bigint := (page->>'next_seq')::bigint;
BEGIN
  RETURN jsonb_build_object('changes', page->'changes',
    'has_more', next_seq < (page->>'high_seq')::bigint,
    'next_cursor', app_private.sign_sync_cursor(
      device_id, 'pull', next_seq, NULL, statement_timestamp() + interval '2160 hours'));
END;
$$;

CREATE FUNCTION app_private.read_sync_snapshot_page(
  device_id uuid, target_snapshot uuid, page_token text DEFAULT NULL, page_size integer DEFAULT 100
)
RETURNS jsonb
LANGUAGE plpgsql STABLE SET search_path = ''
AS $$
DECLARE
  after_item bigint := CASE WHEN page_token IS NULL THEN 0
    ELSE app_private.verify_sync_cursor(device_id, page_token, 'snapshot', target_snapshot) END;
  page jsonb := app_private.read_sync_snapshot(device_id, target_snapshot, after_item, page_size);
  expiry timestamptz;
BEGIN
  IF (page->>'has_more')::boolean THEN
    SELECT expires_at INTO STRICT expiry FROM app_private.snapshot_sessions WHERE id = target_snapshot;
    RETURN jsonb_build_object('items', page->'items', 'has_more', true,
      'next_page_token', app_private.sign_sync_cursor(
        device_id, 'snapshot', (page->>'next_item')::bigint, target_snapshot, expiry));
  END IF;

  RETURN jsonb_build_object('items', page->'items', 'has_more', false,
    'tail_cursor', app_private.sign_sync_cursor(
      device_id, 'pull', (page->>'tail_seq')::bigint, NULL, statement_timestamp() + interval '2160 hours'));
END;
$$;

RESET ROLE;
COMMIT;
