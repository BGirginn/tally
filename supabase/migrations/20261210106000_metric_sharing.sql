BEGIN;
SET LOCAL ROLE tally_data_owner;

CREATE TABLE app_data.blocks (
  blocker_id uuid NOT NULL REFERENCES app_data.profiles (id) ON DELETE CASCADE,
  blocked_id uuid NOT NULL REFERENCES app_data.profiles (id) ON DELETE CASCADE,
  created_at timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (blocker_id, blocked_id),
  CHECK (blocker_id <> blocked_id)
);
CREATE INDEX blocks_blocked_idx ON app_data.blocks (blocked_id, blocker_id);

CREATE TABLE app_data.metric_mappings (
  id uuid PRIMARY KEY DEFAULT pg_catalog.gen_random_uuid(),
  source_tracker_id uuid NOT NULL,
  source_metric_id uuid NOT NULL,
  source_revision integer NOT NULL,
  target_tracker_id uuid NOT NULL,
  target_metric_id uuid NOT NULL,
  target_revision integer NOT NULL,
  approved_by uuid REFERENCES app_data.profiles (id) ON DELETE SET NULL,
  approved_at timestamptz NOT NULL DEFAULT now(),
  revoked_at timestamptz,
  FOREIGN KEY (source_tracker_id, source_metric_id, source_revision)
    REFERENCES app_data.metric_revisions (tracker_id, metric_id, revision) ON DELETE CASCADE,
  FOREIGN KEY (target_tracker_id, target_metric_id, target_revision)
    REFERENCES app_data.metric_revisions (tracker_id, metric_id, revision) ON DELETE CASCADE,
  UNIQUE (id, source_metric_id, target_tracker_id, target_metric_id),
  CHECK (source_tracker_id <> target_tracker_id)
);
CREATE UNIQUE INDEX metric_mappings_active_pair_idx ON app_data.metric_mappings
  (source_metric_id, source_revision, target_metric_id, target_revision) WHERE revoked_at IS NULL;

ALTER TABLE app_data.participations ADD UNIQUE (tracker_id, group_id, user_id);
CREATE TABLE app_data.entry_shares (
  id uuid PRIMARY KEY DEFAULT pg_catalog.gen_random_uuid(),
  user_id uuid NOT NULL,
  entry_id uuid NOT NULL,
  source_tracker_id uuid NOT NULL,
  target_tracker_id uuid NOT NULL,
  group_id uuid NOT NULL,
  join_epoch bigint NOT NULL CHECK (join_epoch > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  revoked_at timestamptz,
  FOREIGN KEY (user_id, entry_id, source_tracker_id)
    REFERENCES app_data.entries (user_id, id, tracker_id) ON DELETE CASCADE,
  FOREIGN KEY (target_tracker_id, group_id, user_id)
    REFERENCES app_data.participations (tracker_id, group_id, user_id) ON DELETE CASCADE,
  UNIQUE (id, user_id, entry_id, target_tracker_id)
);
CREATE UNIQUE INDEX entry_shares_active_target_idx ON app_data.entry_shares
  (user_id, entry_id, target_tracker_id) WHERE revoked_at IS NULL;
CREATE INDEX entry_shares_group_tracker_idx ON app_data.entry_shares (target_tracker_id)
  WHERE revoked_at IS NULL;

CREATE TABLE app_data.share_metric_bindings (
  share_id uuid NOT NULL,
  user_id uuid NOT NULL,
  entry_id uuid NOT NULL,
  target_tracker_id uuid NOT NULL,
  mapping_id uuid NOT NULL,
  source_metric_id uuid NOT NULL,
  target_metric_id uuid NOT NULL,
  PRIMARY KEY (share_id, source_metric_id),
  UNIQUE (share_id, target_metric_id),
  FOREIGN KEY (share_id, user_id, entry_id, target_tracker_id)
    REFERENCES app_data.entry_shares (id, user_id, entry_id, target_tracker_id) ON DELETE CASCADE,
  FOREIGN KEY (user_id, entry_id, source_metric_id)
    REFERENCES app_data.entry_values (user_id, entry_id, metric_id) ON DELETE CASCADE,
  FOREIGN KEY (mapping_id, source_metric_id, target_tracker_id, target_metric_id)
    REFERENCES app_data.metric_mappings (id, source_metric_id, target_tracker_id, target_metric_id)
    ON DELETE CASCADE
);

CREATE VIEW app_private.eligible_metric_mappings WITH (security_invoker = true) AS
SELECT m.*
FROM app_data.metric_mappings AS m
JOIN app_data.trackers AS source_tracker ON source_tracker.id = m.source_tracker_id
JOIN app_data.trackers AS target_tracker ON target_tracker.id = m.target_tracker_id
JOIN app_data.metrics AS source_metric ON source_metric.id = m.source_metric_id
JOIN app_data.metrics AS target_metric ON target_metric.id = m.target_metric_id
JOIN app_data.metric_revisions AS source_rev
  ON source_rev.metric_id = m.source_metric_id AND source_rev.revision = m.source_revision
JOIN app_data.metric_revisions AS target_rev
  ON target_rev.metric_id = m.target_metric_id AND target_rev.revision = m.target_revision
JOIN LATERAL (
  SELECT sensitive FROM app_data.metric_revisions
  WHERE tracker_id = m.source_tracker_id AND metric_id = m.source_metric_id
  ORDER BY tracker_version DESC, revision DESC LIMIT 1
) AS source_latest ON NOT source_latest.sensitive
JOIN LATERAL (
  SELECT sensitive FROM app_data.metric_revisions
  WHERE tracker_id = m.target_tracker_id AND metric_id = m.target_metric_id
  ORDER BY tracker_version DESC, revision DESC LIMIT 1
) AS target_latest ON NOT target_latest.sensitive
WHERE m.revoked_at IS NULL
  AND source_tracker.scope = 'user' AND target_tracker.scope = 'group'
  AND source_tracker.privacy_class = 'normal' AND target_tracker.privacy_class = 'normal'
  AND source_tracker.archived_at IS NULL AND target_tracker.archived_at IS NULL
  AND source_metric.kind IN ('number', 'counter', 'duration', 'distance')
  AND source_metric.kind = target_metric.kind AND source_metric.dimension_key = target_metric.dimension_key
  AND NOT source_rev.sensitive AND NOT target_rev.sensitive;

CREATE FUNCTION app_private.approve_metric_mapping(
  source_id uuid, source_rev integer, target_id uuid, target_rev integer
)
RETURNS uuid
LANGUAGE plpgsql SET search_path = ''
AS $$
DECLARE
  principal uuid := auth.uid();
  target_group uuid;
  source_tracker uuid;
  target_tracker uuid;
  mapping_id uuid;
BEGIN
  SELECT t.group_id, t.id INTO target_group, target_tracker
  FROM app_data.trackers t JOIN app_data.metrics m ON m.tracker_id = t.id
  WHERE m.id = target_id;
  PERFORM 1 FROM app_data.groups WHERE id = target_group FOR UPDATE;
  IF NOT EXISTS (
    SELECT 1 FROM app_data.memberships membership
    JOIN app_data.profiles p ON p.id = membership.user_id
    WHERE membership.group_id = target_group AND membership.user_id = principal
      AND membership.status = 'active' AND membership.role IN ('owner', 'admin') AND p.deleted_at IS NULL
  ) THEN
    RAISE EXCEPTION 'Group management access required' USING ERRCODE = '42501';
  END IF;
  SELECT t.id INTO source_tracker
  FROM app_data.metrics m JOIN app_data.trackers t ON t.id = m.tracker_id
  JOIN app_data.participations p ON p.tracker_id = target_tracker AND p.user_id = t.owner_user_id
  JOIN app_data.memberships member ON member.group_id = p.group_id AND member.user_id = p.user_id
  JOIN app_data.profiles author ON author.id = p.user_id
  WHERE m.id = source_id AND p.active AND member.status = 'active' AND author.deleted_at IS NULL;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Metric is unavailable' USING ERRCODE = '22023';
  END IF;
  INSERT INTO app_data.metric_mappings (source_tracker_id, source_metric_id, source_revision,
    target_tracker_id, target_metric_id, target_revision, approved_by)
  VALUES (source_tracker, source_id, source_rev, target_tracker, target_id, target_rev, principal)
  RETURNING id INTO mapping_id;
  IF NOT EXISTS (SELECT 1 FROM app_private.eligible_metric_mappings WHERE id = mapping_id) THEN
    RAISE EXCEPTION 'Metric revisions are not eligible for sharing' USING ERRCODE = '22023';
  END IF;
  RETURN mapping_id;
END;
$$;

CREATE FUNCTION app_private.create_entry_share(
  source_entry uuid, target_tracker uuid, expected_epoch bigint, mappings uuid[]
)
RETURNS uuid
LANGUAGE plpgsql SET search_path = ''
AS $$
DECLARE
  principal uuid := auth.uid();
  target_group uuid;
  source_tracker uuid;
  membership_generation bigint;
  share_id uuid;
  selected_count integer;
BEGIN
  IF principal IS NULL THEN
    RAISE EXCEPTION 'Sign-in required' USING ERRCODE = '42501';
  END IF;
  IF mappings IS NULL OR cardinality(mappings) NOT BETWEEN 1 AND 16 THEN
    RAISE EXCEPTION 'Select 1 to 16 mappings' USING ERRCODE = '22023';
  END IF;
  SELECT group_id INTO target_group FROM app_data.trackers WHERE id = target_tracker AND scope = 'group';
  PERFORM 1 FROM app_data.groups WHERE id = target_group FOR UPDATE;
  SELECT m.join_epoch INTO membership_generation
  FROM app_data.memberships m JOIN app_data.profiles p ON p.id = m.user_id
  JOIN app_data.participations participation ON participation.group_id = m.group_id
    AND participation.user_id = m.user_id
  WHERE m.group_id = target_group AND m.user_id = principal AND m.status = 'active'
    AND m.access_epoch = expected_epoch AND p.deleted_at IS NULL
    AND participation.tracker_id = target_tracker AND participation.active;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Active participation and current membership required' USING ERRCODE = '42501';
  END IF;

  SELECT tracker_id INTO source_tracker FROM app_data.entries
  WHERE user_id = principal AND id = source_entry AND deleted_at IS NULL
    AND source IN ('manual', 'timer');
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Entry is unavailable for sharing' USING ERRCODE = '22023';
  END IF;

  INSERT INTO app_data.entry_shares (user_id, entry_id, source_tracker_id, target_tracker_id, group_id, join_epoch)
  VALUES (principal, source_entry, source_tracker, target_tracker, target_group, membership_generation)
  RETURNING id INTO share_id;
  INSERT INTO app_data.share_metric_bindings
    (share_id, user_id, entry_id, target_tracker_id, mapping_id, source_metric_id, target_metric_id)
  SELECT share_id, principal, source_entry, target_tracker, m.id, m.source_metric_id, m.target_metric_id
  FROM app_private.eligible_metric_mappings m
  JOIN app_data.entry_values v ON v.metric_id = m.source_metric_id AND v.metric_revision = m.source_revision
  WHERE m.id = ANY (mappings) AND m.source_tracker_id = source_tracker AND m.target_tracker_id = target_tracker
    AND v.user_id = principal AND v.entry_id = source_entry;
  GET DIAGNOSTICS selected_count = ROW_COUNT;
  IF selected_count <> cardinality(mappings) THEN
    RAISE EXCEPTION 'Select eligible, distinct mappings from the entry' USING ERRCODE = '22023';
  END IF;
  RETURN share_id;
END;
$$;

CREATE FUNCTION app_private.revoke_entry_share(selected_share uuid)
RETURNS void
LANGUAGE plpgsql SET search_path = ''
AS $$
DECLARE
  principal uuid := auth.uid();
BEGIN
  IF principal IS NULL THEN
    RAISE EXCEPTION 'Sign-in required' USING ERRCODE = '42501';
  END IF;
  UPDATE app_data.entry_shares SET revoked_at = pg_catalog.clock_timestamp()
  WHERE id = selected_share AND user_id = principal AND revoked_at IS NULL;
END;
$$;

-- Internal viewer-filtered input for later projections; there is no client grant.
CREATE FUNCTION app_private.group_metric_contributions(target_tracker uuid)
RETURNS TABLE (target_metric_id uuid, value_num numeric, trust smallint, edited boolean)
LANGUAGE plpgsql STABLE SET search_path = ''
AS $$
BEGIN
  RETURN QUERY
  SELECT b.target_metric_id, v.value_num, e.trust, e.edited_at IS NOT NULL
  FROM app_data.entry_shares s
  JOIN app_data.memberships viewer ON viewer.group_id = s.group_id
    AND viewer.user_id = auth.uid() AND viewer.status = 'active'
  JOIN app_data.profiles viewer_profile ON viewer_profile.id = viewer.user_id
    AND viewer_profile.deleted_at IS NULL
  JOIN app_data.memberships author ON author.group_id = s.group_id
    AND author.user_id = s.user_id AND author.status = 'active' AND author.join_epoch = s.join_epoch
  JOIN app_data.profiles author_profile ON author_profile.id = author.user_id
    AND author_profile.deleted_at IS NULL
  JOIN app_data.participations participation ON participation.tracker_id = s.target_tracker_id
    AND participation.user_id = s.user_id AND participation.active
  JOIN app_data.entries e ON e.user_id = s.user_id AND e.id = s.entry_id
  JOIN app_data.share_metric_bindings b ON b.share_id = s.id
  JOIN app_private.eligible_metric_mappings m ON m.id = b.mapping_id
  JOIN app_data.entry_values v ON v.user_id = b.user_id AND v.entry_id = b.entry_id
    AND v.metric_id = b.source_metric_id AND v.metric_revision = m.source_revision
  WHERE s.target_tracker_id = target_tracker AND s.revoked_at IS NULL AND e.deleted_at IS NULL
    AND e.source IN ('manual', 'timer')
    AND NOT EXISTS (
      SELECT 1 FROM app_data.blocks block
      WHERE (block.blocker_id = viewer.user_id AND block.blocked_id = author.user_id)
         OR (block.blocker_id = author.user_id AND block.blocked_id = viewer.user_id)
    );
END;
$$;

CREATE FUNCTION app_private.guard_revoked_share()
RETURNS trigger
LANGUAGE plpgsql SET search_path = ''
AS $$
BEGIN
  IF OLD.revoked_at IS NOT NULL AND NEW.revoked_at IS DISTINCT FROM OLD.revoked_at THEN
    RAISE EXCEPTION 'Revocations are permanent' USING ERRCODE = '55000';
  END IF;
  RETURN NEW;
END;
$$;

CREATE TRIGGER share_revocation_guard BEFORE UPDATE OF revoked_at ON app_data.entry_shares
FOR EACH ROW EXECUTE FUNCTION app_private.guard_revoked_share();
CREATE TRIGGER mapping_revocation_guard BEFORE UPDATE OF revoked_at ON app_data.metric_mappings
FOR EACH ROW EXECUTE FUNCTION app_private.guard_revoked_share();

CREATE FUNCTION app_private.bump_share_access_epoch()
RETURNS trigger
LANGUAGE plpgsql SET search_path = ''
AS $$
BEGIN
  UPDATE app_data.groups AS g SET access_epoch = g.access_epoch + 1
  FROM app_data.trackers AS t WHERE t.id = NEW.target_tracker_id AND g.id = t.group_id;
  RETURN NULL;
END;
$$;

CREATE TRIGGER share_access_changed AFTER UPDATE OF revoked_at ON app_data.entry_shares
FOR EACH ROW WHEN (OLD.revoked_at IS NULL AND NEW.revoked_at IS NOT NULL)
EXECUTE FUNCTION app_private.bump_share_access_epoch();
CREATE TRIGGER mapping_access_changed AFTER UPDATE OF revoked_at ON app_data.metric_mappings
FOR EACH ROW WHEN (OLD.revoked_at IS NULL AND NEW.revoked_at IS NOT NULL)
EXECUTE FUNCTION app_private.bump_share_access_epoch();

CREATE FUNCTION app_private.bump_block_access_epoch()
RETURNS trigger
LANGUAGE plpgsql SET search_path = ''
AS $$
DECLARE
  blocker uuid;
  blocked uuid;
  affected_group uuid;
BEGIN
  IF TG_OP = 'INSERT' THEN
    blocker := NEW.blocker_id;
    blocked := NEW.blocked_id;
  ELSE
    blocker := OLD.blocker_id;
    blocked := OLD.blocked_id;
  END IF;
  FOR affected_group IN
    SELECT a.group_id FROM app_data.memberships a JOIN app_data.memberships b USING (group_id)
    WHERE a.user_id = blocker AND b.user_id = blocked AND a.status = 'active' AND b.status = 'active'
    ORDER BY a.group_id
  LOOP
    UPDATE app_data.groups SET access_epoch = access_epoch + 1 WHERE id = affected_group;
  END LOOP;
  RETURN NULL;
END;
$$;

CREATE TRIGGER block_access_changed AFTER INSERT OR DELETE ON app_data.blocks
FOR EACH ROW EXECUTE FUNCTION app_private.bump_block_access_epoch();

CREATE FUNCTION app_private.revoke_inactive_participation_shares()
RETURNS trigger
LANGUAGE plpgsql SET search_path = ''
AS $$
BEGIN
  UPDATE app_data.entry_shares SET revoked_at = pg_catalog.clock_timestamp()
  WHERE user_id = NEW.user_id AND target_tracker_id = NEW.tracker_id AND revoked_at IS NULL;
  RETURN NULL;
END;
$$;

CREATE TRIGGER participation_shares_inactive AFTER UPDATE OF active ON app_data.participations
FOR EACH ROW WHEN (OLD.active AND NOT NEW.active)
EXECUTE FUNCTION app_private.revoke_inactive_participation_shares();

CREATE FUNCTION app_private.revoke_private_tracker_mappings()
RETURNS trigger
LANGUAGE plpgsql SET search_path = ''
AS $$
BEGIN
  UPDATE app_data.metric_mappings SET revoked_at = pg_catalog.clock_timestamp()
  WHERE revoked_at IS NULL AND (source_tracker_id = NEW.id OR target_tracker_id = NEW.id);
  RETURN NULL;
END;
$$;

CREATE TRIGGER private_tracker_mappings AFTER UPDATE OF privacy_class, archived_at ON app_data.trackers
FOR EACH ROW WHEN (NEW.privacy_class = 'sensitive' OR NEW.archived_at IS NOT NULL)
EXECUTE FUNCTION app_private.revoke_private_tracker_mappings();

CREATE FUNCTION app_private.revoke_sensitive_metric_mappings()
RETURNS trigger
LANGUAGE plpgsql SET search_path = ''
AS $$
BEGIN
  UPDATE app_data.metric_mappings SET revoked_at = pg_catalog.clock_timestamp()
  WHERE revoked_at IS NULL AND (source_metric_id = NEW.metric_id OR target_metric_id = NEW.metric_id);
  RETURN NULL;
END;
$$;

CREATE TRIGGER sensitive_metric_mappings AFTER INSERT ON app_data.metric_revisions
FOR EACH ROW WHEN (NEW.sensitive) EXECUTE FUNCTION app_private.revoke_sensitive_metric_mappings();

CREATE FUNCTION app_private.revoke_unavailable_entry_shares()
RETURNS trigger
LANGUAGE plpgsql SET search_path = ''
AS $$
BEGIN
  UPDATE app_data.entry_shares SET revoked_at = pg_catalog.clock_timestamp()
  WHERE user_id = NEW.user_id AND entry_id = NEW.id AND revoked_at IS NULL;
  RETURN NULL;
END;
$$;

CREATE TRIGGER unavailable_entry_shares AFTER UPDATE OF source, deleted_at ON app_data.entries
FOR EACH ROW WHEN (NEW.deleted_at IS NOT NULL OR NEW.source NOT IN ('manual', 'timer'))
EXECUTE FUNCTION app_private.revoke_unavailable_entry_shares();

ALTER TABLE app_data.blocks ENABLE ROW LEVEL SECURITY;
ALTER TABLE app_data.blocks FORCE ROW LEVEL SECURITY;
ALTER TABLE app_data.metric_mappings ENABLE ROW LEVEL SECURITY;
ALTER TABLE app_data.metric_mappings FORCE ROW LEVEL SECURITY;
ALTER TABLE app_data.entry_shares ENABLE ROW LEVEL SECURITY;
ALTER TABLE app_data.entry_shares FORCE ROW LEVEL SECURITY;
ALTER TABLE app_data.share_metric_bindings ENABLE ROW LEVEL SECURITY;
ALTER TABLE app_data.share_metric_bindings FORCE ROW LEVEL SECURITY;

RESET ROLE;
COMMIT;
