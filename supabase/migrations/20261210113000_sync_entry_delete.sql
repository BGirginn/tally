BEGIN;
SET LOCAL ROLE tally_data_owner;

CREATE TABLE app_private.sync_rate_limits (
  user_id uuid PRIMARY KEY REFERENCES app_private.sync_heads(user_id) ON DELETE CASCADE,
  minute_started timestamptz NOT NULL,
  used integer NOT NULL CHECK (used BETWEEN 1 AND 120)
);
ALTER TABLE app_private.sync_rate_limits ENABLE ROW LEVEL SECURITY;
ALTER TABLE app_private.sync_rate_limits FORCE ROW LEVEL SECURITY;

CREATE FUNCTION app_private.charge_sync_mutation()
RETURNS void
LANGUAGE plpgsql SET search_path = ''
AS $$
DECLARE
  principal uuid := app_private.lock_sync_account();
  active_minute timestamptz := date_trunc('minute', statement_timestamp(), 'UTC');
BEGIN
  INSERT INTO app_private.sync_rate_limits AS limits (user_id, minute_started, used)
  VALUES (principal, active_minute, 1)
  ON CONFLICT (user_id) DO UPDATE
  SET minute_started = greatest(limits.minute_started, active_minute),
      used = CASE WHEN limits.minute_started < active_minute THEN 1 ELSE limits.used + 1 END
  WHERE limits.minute_started < active_minute OR limits.used < 120;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'rate_limited' USING ERRCODE = 'PT429';
  END IF;
END;
$$;

-- Share creation already acquires its group lock. A write to the entry
-- serializes it against deletion, even under repeatable read.
CREATE FUNCTION app_private.guard_share_live_entry()
RETURNS trigger
LANGUAGE plpgsql SET search_path = ''
AS $$
BEGIN
  UPDATE app_data.entries AS e SET children_version = e.children_version + 1
  WHERE (e.user_id, e.id) = (NEW.user_id, NEW.entry_id)
    AND e.deleted_at IS NULL AND e.source IN ('manual', 'timer');
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Entry is unavailable for sharing' USING ERRCODE = '22023';
  END IF;
  RETURN NEW;
END;
$$;

CREATE TRIGGER entry_share_live_entry
BEFORE INSERT ON app_data.entry_shares
FOR EACH ROW EXECUTE FUNCTION app_private.guard_share_live_entry();

CREATE OR REPLACE FUNCTION app_private.revoke_entry_share(selected_share uuid)
RETURNS void
LANGUAGE plpgsql SET search_path = ''
AS $$
DECLARE
  principal uuid := auth.uid();
BEGIN
  IF principal IS NULL THEN
    RAISE EXCEPTION 'Sign-in required' USING ERRCODE = '42501';
  END IF;
  PERFORM 1 FROM app_data.groups g
  WHERE g.id = (SELECT s.group_id FROM app_data.entry_shares s
    WHERE s.id = selected_share AND s.user_id = principal AND s.revoked_at IS NULL)
  FOR UPDATE;

  UPDATE app_data.entry_shares SET revoked_at = clock_timestamp()
  WHERE id = selected_share AND user_id = principal AND revoked_at IS NULL;
END;
$$;

CREATE FUNCTION app_private.delete_entry_sync(
  device_id uuid, operation_id uuid, target_entry uuid, base_revision bigint, dependencies uuid[]
)
RETURNS jsonb
LANGUAGE plpgsql SET search_path = ''
AS $$
DECLARE
  principal uuid := app_private.require_sync_device(device_id);
  request_body jsonb;
  result_payload jsonb;
  entry app_data.entries%ROWTYPE;
  group_plan uuid[];
  outcome app_private.sync_receipt_status := 'applied';
  outcome_code text;
  outcome_revision bigint;
BEGIN
  IF operation_id IS NULL OR target_entry IS NULL OR base_revision IS NULL OR base_revision < 0
    OR dependencies IS NULL OR cardinality(dependencies) > 16
    OR coalesce(array_ndims(dependencies), 1) <> 1 OR array_position(dependencies, NULL) IS NOT NULL
    OR operation_id = ANY(dependencies) THEN
    RAISE EXCEPTION 'Invalid entry deletion mutation' USING ERRCODE = '22023';
  END IF;
  request_body := jsonb_build_object(
    'mutation_id', operation_id, 'base_revision', base_revision::text, 'depends_on', dependencies,
    'entity_type', 'entry', 'operation', 'delete', 'record', jsonb_build_object('id', target_entry)
  );

  SELECT coalesce(array_agg(DISTINCT s.group_id ORDER BY s.group_id), ARRAY[]::uuid[]) INTO group_plan
  FROM app_data.entry_shares s
  WHERE (s.user_id, s.entry_id) = (principal, target_entry) AND s.revoked_at IS NULL;

  PERFORM 1 FROM app_data.groups g WHERE g.id = ANY(group_plan) ORDER BY g.id FOR UPDATE;
  result_payload := app_private.sync_mutation_receipt(device_id, operation_id, request_body);
  IF result_payload IS NOT NULL THEN
    RETURN result_payload;
  END IF;

  IF EXISTS (
    SELECT 1 FROM unnest(dependencies) dependency(id)
    WHERE NOT EXISTS (SELECT 1 FROM app_private.sync_receipts r
      WHERE (r.user_id, r.mutation_id) = (principal, dependency.id) AND r.status = 'applied')
  ) THEN
    RETURN jsonb_build_object('status', 'deferred', 'mutation_id', operation_id,
      'entity_id', target_entry, 'code', 'dependency_pending');
  END IF;

  PERFORM app_private.charge_sync_mutation();
  SELECT e.* INTO entry FROM app_data.entries e
  WHERE (e.user_id, e.id) = (principal, target_entry) FOR NO KEY UPDATE;

  IF NOT FOUND THEN
    outcome := 'rejected';
    outcome_code := 'not_found';
  ELSIF base_revision = 0 OR base_revision > entry.revision THEN
    outcome := 'conflict';
    outcome_code := 'version_conflict';
    outcome_revision := entry.revision;
  ELSIF entry.deleted_at IS NOT NULL THEN
    outcome_revision := entry.revision;
  ELSE
    IF EXISTS (
      SELECT 1 FROM app_data.entry_shares s
      WHERE (s.user_id, s.entry_id) = (principal, target_entry)
        AND s.revoked_at IS NULL AND NOT (s.group_id = ANY(group_plan))
    ) THEN
      RAISE EXCEPTION 'Entry share scope changed, retry transaction' USING ERRCODE = '40001';
    END IF;

    UPDATE app_data.entries e
    SET deleted_at = clock_timestamp(), updated_at = clock_timestamp(), revision = entry.revision + 1
    WHERE (e.user_id, e.id) = (principal, target_entry)
    RETURNING e.revision INTO outcome_revision;
    PERFORM app_private.append_sync_entity_change('entry', target_entry, 'delete', outcome_revision);
  END IF;

  PERFORM app_private.record_sync_receipt(device_id, operation_id, request_body, outcome,
    target_entry, outcome_revision, outcome_code);
  RETURN app_private.sync_mutation_receipt(device_id, operation_id, request_body);
END;
$$;

RESET ROLE;
COMMIT;
