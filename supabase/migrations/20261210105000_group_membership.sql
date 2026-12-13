BEGIN;
SET LOCAL ROLE tally_data_owner;

CREATE TYPE app_data.group_role AS ENUM ('owner', 'admin', 'member');
CREATE TYPE app_data.membership_status AS ENUM ('active', 'left', 'removed');
CREATE TYPE app_data.share_policy AS ENUM ('manual', 'all');

CREATE TABLE app_data.groups (
  id uuid PRIMARY KEY DEFAULT pg_catalog.gen_random_uuid(),
  owner_user_id uuid NOT NULL,
  owner_role app_data.group_role GENERATED ALWAYS AS ('owner'::app_data.group_role) STORED,
  owner_status app_data.membership_status GENERATED ALWAYS AS ('active'::app_data.membership_status) STORED,
  name text NOT NULL CHECK (char_length(name) BETWEEN 1 AND 100 AND btrim(name) <> ''),
  tz text NOT NULL CHECK (app_private.is_timezone_name(tz)),
  week_start smallint NOT NULL DEFAULT 1 CHECK (week_start BETWEEN 1 AND 7),
  access_epoch bigint NOT NULL DEFAULT 1 CHECK (access_epoch > 0),
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE app_data.memberships (
  group_id uuid NOT NULL REFERENCES app_data.groups (id) ON DELETE CASCADE,
  user_id uuid NOT NULL REFERENCES app_data.profiles (id) ON DELETE CASCADE,
  role app_data.group_role NOT NULL DEFAULT 'member',
  status app_data.membership_status NOT NULL DEFAULT 'active',
  access_epoch bigint NOT NULL CHECK (access_epoch > 0),
  join_epoch bigint NOT NULL CHECK (join_epoch BETWEEN 1 AND access_epoch),
  leaderboard_opt_out boolean NOT NULL DEFAULT false,
  joined_at timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (group_id, user_id),
  UNIQUE (group_id, user_id, role, status)
);

CREATE UNIQUE INDEX memberships_one_active_owner
  ON app_data.memberships (group_id) WHERE role = 'owner' AND status = 'active';
CREATE INDEX memberships_active_for_user
  ON app_data.memberships (user_id, group_id) WHERE status = 'active';

-- An active owner is mandatory at commit, including during ownership changes.
ALTER TABLE app_data.groups ADD CONSTRAINT groups_active_owner_fk
  FOREIGN KEY (id, owner_user_id, owner_role, owner_status)
  REFERENCES app_data.memberships (group_id, user_id, role, status)
  DEFERRABLE INITIALLY DEFERRED;

ALTER TABLE app_data.trackers
  ADD UNIQUE (id, group_id),
  ADD FOREIGN KEY (group_id) REFERENCES app_data.groups (id) ON DELETE CASCADE;

CREATE TABLE app_private.invites (
  id uuid PRIMARY KEY DEFAULT pg_catalog.gen_random_uuid(),
  group_id uuid NOT NULL REFERENCES app_data.groups (id) ON DELETE CASCADE,
  token_hash bytea NOT NULL UNIQUE CHECK (octet_length(token_hash) = 32),
  max_uses smallint NOT NULL CHECK (max_uses BETWEEN 1 AND 50),
  uses smallint NOT NULL DEFAULT 0 CHECK (uses BETWEEN 0 AND max_uses),
  created_at timestamptz NOT NULL DEFAULT now(),
  expires_at timestamptz NOT NULL CHECK (
    expires_at BETWEEN created_at + INTERVAL '60 seconds' AND created_at + INTERVAL '7 days'
  ),
  revoked_at timestamptz
);
CREATE INDEX invites_group_idx ON app_private.invites (group_id);

CREATE TABLE app_data.participations (
  tracker_id uuid NOT NULL,
  group_id uuid NOT NULL,
  user_id uuid NOT NULL,
  active boolean NOT NULL DEFAULT true,
  share_policy app_data.share_policy NOT NULL DEFAULT 'manual',
  leaderboard_opt_in boolean NOT NULL DEFAULT false,
  joined_at timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (tracker_id, user_id),
  FOREIGN KEY (tracker_id, group_id) REFERENCES app_data.trackers (id, group_id) ON DELETE CASCADE,
  FOREIGN KEY (group_id, user_id) REFERENCES app_data.memberships (group_id, user_id) ON DELETE CASCADE
);
CREATE INDEX participations_membership_idx ON app_data.participations (group_id, user_id);

CREATE FUNCTION app_private.guard_group_epoch()
RETURNS trigger
LANGUAGE plpgsql SET search_path = ''
AS $$
BEGIN
  IF NEW.id IS DISTINCT FROM OLD.id OR NEW.access_epoch < OLD.access_epoch THEN
    RAISE EXCEPTION 'Group identity and access epochs cannot regress' USING ERRCODE = '55000';
  END IF;
  IF ROW(NEW.name, NEW.tz, NEW.week_start, NEW.owner_user_id)
        IS DISTINCT FROM ROW(OLD.name, OLD.tz, OLD.week_start, OLD.owner_user_id) THEN
    NEW.access_epoch := OLD.access_epoch + 1;
  END IF;
  RETURN NEW;
END;
$$;

CREATE TRIGGER group_epoch_guard
BEFORE UPDATE ON app_data.groups
FOR EACH ROW EXECUTE FUNCTION app_private.guard_group_epoch();

CREATE FUNCTION app_private.assign_membership_epoch()
RETURNS trigger
LANGUAGE plpgsql SET search_path = ''
AS $$
BEGIN
  IF TG_OP = 'DELETE' THEN
    UPDATE app_data.groups SET access_epoch = access_epoch + 1 WHERE id = OLD.group_id;
    RETURN OLD;
  END IF;
  IF TG_OP = 'UPDATE' THEN
    IF ROW(NEW.group_id, NEW.user_id) IS DISTINCT FROM ROW(OLD.group_id, OLD.user_id) THEN
      RAISE EXCEPTION 'Membership identity is immutable' USING ERRCODE = '55000';
    END IF;
    IF ROW(NEW.role, NEW.status, NEW.leaderboard_opt_out)
          IS NOT DISTINCT FROM ROW(OLD.role, OLD.status, OLD.leaderboard_opt_out) THEN
      NEW.access_epoch := OLD.access_epoch;
      NEW.join_epoch := OLD.join_epoch;
      NEW.joined_at := OLD.joined_at;
      RETURN NEW;
    END IF;
    IF OLD.status <> 'active' AND NEW.status = 'active' THEN
      NEW.joined_at := pg_catalog.clock_timestamp();
    ELSE
      NEW.joined_at := OLD.joined_at;
    END IF;
  END IF;
  UPDATE app_data.groups SET access_epoch = access_epoch + 1 WHERE id = NEW.group_id
    RETURNING access_epoch INTO NEW.access_epoch;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Unknown membership group' USING ERRCODE = '23503';
  END IF;
  IF TG_OP = 'INSERT' OR (OLD.status <> 'active' AND NEW.status = 'active') THEN
    NEW.join_epoch := NEW.access_epoch;
  ELSE
    NEW.join_epoch := OLD.join_epoch;
  END IF;
  RETURN NEW;
END;
$$;

CREATE TRIGGER membership_epoch
BEFORE INSERT OR UPDATE OR DELETE ON app_data.memberships
FOR EACH ROW EXECUTE FUNCTION app_private.assign_membership_epoch();

CREATE FUNCTION app_private.guard_participation_membership()
RETURNS trigger
LANGUAGE plpgsql SET search_path = ''
AS $$
BEGIN
  IF TG_OP = 'DELETE' THEN
    UPDATE app_data.groups SET access_epoch = access_epoch + 1 WHERE id = OLD.group_id;
    RETURN OLD;
  END IF;
  IF NOT NEW.active THEN
    NEW.share_policy := 'manual';
    NEW.leaderboard_opt_in := false;
  END IF;
  IF TG_OP = 'UPDATE' THEN
    IF ROW(NEW.tracker_id, NEW.group_id, NEW.user_id)
        IS DISTINCT FROM ROW(OLD.tracker_id, OLD.group_id, OLD.user_id) THEN
      RAISE EXCEPTION 'Participation identity is immutable' USING ERRCODE = '55000';
    END IF;
    IF ROW(NEW.active, NEW.share_policy, NEW.leaderboard_opt_in)
        IS NOT DISTINCT FROM ROW(OLD.active, OLD.share_policy, OLD.leaderboard_opt_in) THEN
      RETURN NEW;
    END IF;
  END IF;
  UPDATE app_data.groups SET access_epoch = access_epoch + 1 WHERE id = NEW.group_id;
  IF NEW.active THEN
    PERFORM 1 FROM app_data.memberships AS m
      JOIN app_data.profiles AS p ON p.id = m.user_id
      WHERE m.group_id = NEW.group_id AND m.user_id = NEW.user_id AND m.status = 'active'
        AND p.deleted_at IS NULL
      FOR NO KEY UPDATE OF p, m;
    IF NOT FOUND THEN
      RAISE EXCEPTION 'Active group membership is required' USING ERRCODE = '23514';
    END IF;
  END IF;
  RETURN NEW;
END;
$$;

CREATE TRIGGER participation_membership_guard
BEFORE INSERT OR UPDATE OR DELETE ON app_data.participations
FOR EACH ROW EXECUTE FUNCTION app_private.guard_participation_membership();

CREATE FUNCTION app_private.disable_departing_participations()
RETURNS trigger
LANGUAGE plpgsql SET search_path = ''
AS $$
BEGIN
  UPDATE app_data.participations SET active = false, share_policy = 'manual', leaderboard_opt_in = false
    WHERE group_id = NEW.group_id AND user_id = NEW.user_id;
  RETURN NULL;
END;
$$;

CREATE TRIGGER membership_inactive
AFTER UPDATE OF status ON app_data.memberships
FOR EACH ROW WHEN (OLD.status = 'active' AND NEW.status <> 'active')
EXECUTE FUNCTION app_private.disable_departing_participations();

CREATE FUNCTION app_private.redeem_group_invite(supplied_hash bytea)
RETURNS uuid
LANGUAGE plpgsql SET search_path = ''
AS $$
DECLARE
  principal uuid := auth.uid();
  target_group uuid;
  invite app_private.invites%ROWTYPE;
  member_status app_data.membership_status;
BEGIN
  IF principal IS NULL THEN
    RAISE EXCEPTION 'Sign-in required' USING ERRCODE = '42501';
  END IF;

  -- Serialize membership changes on the group before locking the invite.
  SELECT i.group_id INTO target_group FROM app_private.invites i WHERE i.token_hash = supplied_hash;
  PERFORM 1 FROM app_data.groups WHERE id = target_group FOR UPDATE;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Invite unavailable' USING ERRCODE = '22023';
  END IF;
  SELECT * INTO invite FROM app_private.invites
    WHERE token_hash = supplied_hash AND group_id = target_group FOR UPDATE;
  IF NOT FOUND OR invite.revoked_at IS NOT NULL OR invite.expires_at <= pg_catalog.clock_timestamp() THEN
    RAISE EXCEPTION 'Invite unavailable' USING ERRCODE = '22023';
  END IF;
  PERFORM 1 FROM app_data.profiles WHERE id = principal AND deleted_at IS NULL FOR NO KEY UPDATE;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Active profile required' USING ERRCODE = '42501';
  END IF;
  SELECT status INTO member_status FROM app_data.memberships
    WHERE group_id = target_group AND user_id = principal;
  IF member_status = 'active' THEN
    RETURN target_group;
  END IF;
  IF member_status = 'removed' THEN
    RAISE EXCEPTION 'Invite unavailable' USING ERRCODE = '22023';
  END IF;

  UPDATE app_private.invites SET uses = uses + 1
  WHERE id = invite.id AND uses < max_uses AND revoked_at IS NULL
    AND expires_at > pg_catalog.clock_timestamp();
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Invite unavailable' USING ERRCODE = '22023';
  END IF;

  INSERT INTO app_data.memberships (group_id, user_id) VALUES (target_group, principal)
    ON CONFLICT (group_id, user_id) DO UPDATE
    SET status = 'active', role = 'member', leaderboard_opt_out = false;
  RETURN target_group;
END;
$$;

CREATE FUNCTION app_private.transfer_group_owner(target_group uuid, recipient uuid)
RETURNS void
LANGUAGE plpgsql SET search_path = ''
AS $$
DECLARE
  principal uuid := auth.uid();
  current_owner uuid;
BEGIN
  IF principal IS NULL THEN
    RAISE EXCEPTION 'Sign-in required' USING ERRCODE = '42501';
  END IF;
  SELECT owner_user_id INTO current_owner
  FROM app_data.groups WHERE id = target_group FOR UPDATE;
  IF current_owner IS DISTINCT FROM principal THEN
    RAISE EXCEPTION 'Group owner required' USING ERRCODE = '42501';
  END IF;
  IF recipient IS NULL OR recipient = principal THEN
    RAISE EXCEPTION 'Choose another active member' USING ERRCODE = '22023';
  END IF;
  IF (SELECT count(*) FROM (
        SELECT id FROM app_data.profiles
        WHERE id IN (principal, recipient) AND deleted_at IS NULL
        ORDER BY id FOR NO KEY UPDATE
      ) AS active_profiles) <> 2 THEN
    RAISE EXCEPTION 'Active profiles required' USING ERRCODE = '22023';
  END IF;
  PERFORM 1 FROM app_data.memberships
    WHERE group_id = target_group AND user_id = recipient AND status = 'active'
    FOR NO KEY UPDATE;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Choose another active member' USING ERRCODE = '22023';
  END IF;

  UPDATE app_data.memberships SET role = 'member'
    WHERE group_id = target_group AND user_id = principal;
  UPDATE app_data.memberships SET role = 'owner'
    WHERE group_id = target_group AND user_id = recipient;
  UPDATE app_data.groups SET owner_user_id = recipient WHERE id = target_group;
END;
$$;

ALTER TABLE app_data.groups ENABLE ROW LEVEL SECURITY;
ALTER TABLE app_data.groups FORCE ROW LEVEL SECURITY;
ALTER TABLE app_data.memberships ENABLE ROW LEVEL SECURITY;
ALTER TABLE app_data.memberships FORCE ROW LEVEL SECURITY;
ALTER TABLE app_data.participations ENABLE ROW LEVEL SECURITY;
ALTER TABLE app_data.participations FORCE ROW LEVEL SECURITY;
ALTER TABLE app_private.invites ENABLE ROW LEVEL SECURITY;
ALTER TABLE app_private.invites FORCE ROW LEVEL SECURITY;

RESET ROLE;

CREATE POLICY memberships_read_self ON app_data.memberships
  FOR SELECT TO authenticated USING (
    user_id = (SELECT auth.uid()) AND status = 'active'
    AND EXISTS (SELECT 1 FROM app_data.profiles p WHERE p.id = memberships.user_id AND p.deleted_at IS NULL)
  );

CREATE POLICY groups_read_member ON app_data.groups
  FOR SELECT TO authenticated USING (
    EXISTS (SELECT 1 FROM app_data.memberships m WHERE m.group_id = groups.id
      AND m.user_id = (SELECT auth.uid()) AND m.status = 'active')
  );

CREATE POLICY trackers_read_group_member ON app_data.trackers
  FOR SELECT TO authenticated USING (
    scope = 'group' AND EXISTS (SELECT 1 FROM app_data.memberships m WHERE m.group_id = trackers.group_id
      AND m.user_id = (SELECT auth.uid()) AND m.status = 'active')
  );

CREATE POLICY participation_read_self ON app_data.participations
  FOR SELECT TO authenticated USING (
    active AND user_id = (SELECT auth.uid())
    AND EXISTS (SELECT 1 FROM app_data.memberships m WHERE m.group_id = participations.group_id
      AND m.user_id = participations.user_id AND m.status = 'active')
  );

COMMIT;
