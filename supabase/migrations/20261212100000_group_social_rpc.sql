BEGIN;
SET LOCAL ROLE tally_data_owner;

CREATE TABLE app_data.feed_events (
  id uuid PRIMARY KEY DEFAULT pg_catalog.gen_random_uuid(),
  group_id uuid NOT NULL REFERENCES app_data.groups (id) ON DELETE CASCADE,
  actor_id uuid NOT NULL REFERENCES app_data.profiles (id) ON DELETE CASCADE,
  event_type text NOT NULL CHECK (
    event_type IN ('entry_shared', 'streak_milestone', 'group_goal_completed', 'season_summary')
  ),
  source_entry_id uuid,
  payload_projection jsonb NOT NULL DEFAULT '{}'::jsonb,
  created_at timestamptz NOT NULL DEFAULT now(),
  revoked_at timestamptz
);
CREATE INDEX feed_events_group_created_idx
  ON app_data.feed_events (group_id, created_at DESC)
  WHERE revoked_at IS NULL;

CREATE TABLE app_data.feed_reactions (
  event_id uuid NOT NULL REFERENCES app_data.feed_events (id) ON DELETE CASCADE,
  user_id uuid NOT NULL REFERENCES app_data.profiles (id) ON DELETE CASCADE,
  emoji text NOT NULL CHECK (emoji IN ('👏', '🔥', '💪', '🎉')),
  created_at timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (event_id, user_id, emoji)
);

CREATE TABLE app_data.feed_cheers (
  id uuid PRIMARY KEY DEFAULT pg_catalog.gen_random_uuid(),
  event_id uuid NOT NULL REFERENCES app_data.feed_events (id) ON DELETE CASCADE,
  sender_id uuid NOT NULL REFERENCES app_data.profiles (id) ON DELETE CASCADE,
  cheer_key text NOT NULL CHECK (cheer_key IN ('great_going', 'study_together', 'keep_it_up')),
  created_at timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX feed_cheers_event_idx ON app_data.feed_cheers (event_id, created_at);

CREATE TABLE app_data.group_challenges (
  id uuid PRIMARY KEY DEFAULT pg_catalog.gen_random_uuid(),
  group_id uuid NOT NULL REFERENCES app_data.groups (id) ON DELETE CASCADE,
  tracker_id uuid NOT NULL,
  title text NOT NULL CHECK (char_length(btrim(title)) BETWEEN 1 AND 120),
  target_total numeric NOT NULL CHECK (target_total > 0),
  starts_at timestamptz NOT NULL,
  ends_at timestamptz NOT NULL CHECK (ends_at > starts_at),
  timer_only boolean NOT NULL DEFAULT false,
  show_ranking boolean NOT NULL DEFAULT false,
  created_by uuid NOT NULL REFERENCES app_data.profiles (id) ON DELETE CASCADE,
  created_at timestamptz NOT NULL DEFAULT now(),
  FOREIGN KEY (tracker_id, group_id) REFERENCES app_data.trackers (id, group_id) ON DELETE CASCADE
);
CREATE INDEX group_challenges_group_idx ON app_data.group_challenges (group_id, starts_at DESC);

CREATE TABLE app_data.challenge_participants (
  challenge_id uuid NOT NULL REFERENCES app_data.group_challenges (id) ON DELETE CASCADE,
  user_id uuid NOT NULL REFERENCES app_data.profiles (id) ON DELETE CASCADE,
  joined_at timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (challenge_id, user_id)
);

ALTER TABLE app_data.feed_events ENABLE ROW LEVEL SECURITY;
ALTER TABLE app_data.feed_events FORCE ROW LEVEL SECURITY;
ALTER TABLE app_data.feed_reactions ENABLE ROW LEVEL SECURITY;
ALTER TABLE app_data.feed_reactions FORCE ROW LEVEL SECURITY;
ALTER TABLE app_data.feed_cheers ENABLE ROW LEVEL SECURITY;
ALTER TABLE app_data.feed_cheers FORCE ROW LEVEL SECURITY;
ALTER TABLE app_data.group_challenges ENABLE ROW LEVEL SECURITY;
ALTER TABLE app_data.group_challenges FORCE ROW LEVEL SECURITY;
ALTER TABLE app_data.challenge_participants ENABLE ROW LEVEL SECURITY;
ALTER TABLE app_data.challenge_participants FORCE ROW LEVEL SECURITY;

GRANT SELECT ON
  app_data.feed_events,
  app_data.feed_reactions,
  app_data.feed_cheers,
  app_data.group_challenges,
  app_data.challenge_participants
TO authenticated;

RESET ROLE;

CREATE POLICY feed_events_read_member ON app_data.feed_events
  FOR SELECT TO authenticated USING (
    revoked_at IS NULL
    AND EXISTS (
      SELECT 1 FROM app_data.memberships m
      WHERE m.group_id = feed_events.group_id
        AND m.user_id = (SELECT auth.uid())
        AND m.status = 'active'
    )
    AND NOT EXISTS (
      SELECT 1 FROM app_data.blocks b
      WHERE b.blocker_id = (SELECT auth.uid())
        AND b.blocked_id = feed_events.actor_id
    )
  );
CREATE POLICY feed_events_owner_all ON app_data.feed_events
  FOR ALL TO tally_data_owner USING (true) WITH CHECK (true);

CREATE POLICY feed_reactions_read_member ON app_data.feed_reactions
  FOR SELECT TO authenticated USING (
    NOT EXISTS (
      SELECT 1 FROM app_data.blocks b
      WHERE b.blocker_id = (SELECT auth.uid())
        AND b.blocked_id = feed_reactions.user_id
    )
    AND EXISTS (
      SELECT 1 FROM app_data.feed_events ev
      JOIN app_data.memberships m ON m.group_id = ev.group_id
      WHERE ev.id = feed_reactions.event_id
        AND ev.revoked_at IS NULL
        AND m.user_id = (SELECT auth.uid())
        AND m.status = 'active'
        AND NOT EXISTS (
          SELECT 1 FROM app_data.blocks b2
          WHERE b2.blocker_id = (SELECT auth.uid())
            AND b2.blocked_id = ev.actor_id
        )
    )
  );
CREATE POLICY feed_reactions_owner_all ON app_data.feed_reactions
  FOR ALL TO tally_data_owner USING (true) WITH CHECK (true);

CREATE POLICY feed_cheers_read_member ON app_data.feed_cheers
  FOR SELECT TO authenticated USING (
    NOT EXISTS (
      SELECT 1 FROM app_data.blocks b
      WHERE b.blocker_id = (SELECT auth.uid())
        AND b.blocked_id = feed_cheers.sender_id
    )
    AND EXISTS (
      SELECT 1 FROM app_data.feed_events ev
      JOIN app_data.memberships m ON m.group_id = ev.group_id
      WHERE ev.id = feed_cheers.event_id
        AND ev.revoked_at IS NULL
        AND m.user_id = (SELECT auth.uid())
        AND m.status = 'active'
        AND NOT EXISTS (
          SELECT 1 FROM app_data.blocks b2
          WHERE b2.blocker_id = (SELECT auth.uid())
            AND b2.blocked_id = ev.actor_id
        )
    )
  );
CREATE POLICY feed_cheers_owner_all ON app_data.feed_cheers
  FOR ALL TO tally_data_owner USING (true) WITH CHECK (true);

CREATE POLICY group_challenges_read_member ON app_data.group_challenges
  FOR SELECT TO authenticated USING (
    EXISTS (
      SELECT 1 FROM app_data.memberships m
      WHERE m.group_id = group_challenges.group_id
        AND m.user_id = (SELECT auth.uid())
        AND m.status = 'active'
    )
  );
CREATE POLICY group_challenges_owner_all ON app_data.group_challenges
  FOR ALL TO tally_data_owner USING (true) WITH CHECK (true);

CREATE POLICY challenge_participants_read_member ON app_data.challenge_participants
  FOR SELECT TO authenticated USING (
    NOT EXISTS (
      SELECT 1 FROM app_data.blocks b
      WHERE b.blocker_id = (SELECT auth.uid())
        AND b.blocked_id = challenge_participants.user_id
    )
    AND EXISTS (
      SELECT 1 FROM app_data.group_challenges ch
      JOIN app_data.memberships m ON m.group_id = ch.group_id
      WHERE ch.id = challenge_participants.challenge_id
        AND m.user_id = (SELECT auth.uid())
        AND m.status = 'active'
    )
  );
CREATE POLICY challenge_participants_owner_all ON app_data.challenge_participants
  FOR ALL TO tally_data_owner USING (true) WITH CHECK (true);

GRANT USAGE ON SCHEMA tally_api TO tally_data_owner;
GRANT CREATE ON SCHEMA tally_api TO tally_data_owner;
GRANT EXECUTE ON FUNCTION app_private.sync_principal() TO tally_data_owner;

SET LOCAL ROLE tally_data_owner;

CREATE FUNCTION tally_api.group_toggle_reaction_v1(
  target_event_id uuid,
  selected_emoji text
)
RETURNS boolean
LANGUAGE plpgsql SECURITY DEFINER SET search_path = ''
AS $$
DECLARE
  principal uuid := app_private.sync_principal();
  ev app_data.feed_events%ROWTYPE;
BEGIN
  IF selected_emoji IS NULL OR selected_emoji NOT IN ('👏', '🔥', '💪', '🎉') THEN
    RAISE EXCEPTION 'Unsupported reaction emoji' USING ERRCODE = '22023';
  END IF;
  SELECT * INTO ev FROM app_data.feed_events WHERE id = target_event_id AND revoked_at IS NULL;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Feed event unavailable' USING ERRCODE = '42501';
  END IF;
  IF NOT EXISTS (
    SELECT 1 FROM app_data.memberships m
    WHERE m.group_id = ev.group_id AND m.user_id = principal AND m.status = 'active'
  ) OR EXISTS (
    SELECT 1 FROM app_data.blocks b WHERE b.blocker_id = principal AND b.blocked_id = ev.actor_id
  ) THEN
    RAISE EXCEPTION 'Forbidden feed reaction' USING ERRCODE = '42501';
  END IF;

  DELETE FROM app_data.feed_reactions
  WHERE event_id = target_event_id AND user_id = principal AND emoji = selected_emoji;
  IF FOUND THEN
    RETURN false;
  END IF;
  INSERT INTO app_data.feed_reactions (event_id, user_id, emoji)
  VALUES (target_event_id, principal, selected_emoji);
  RETURN true;
END;
$$;

CREATE FUNCTION tally_api.group_send_cheer_v1(
  target_event_id uuid,
  selected_cheer text
)
RETURNS uuid
LANGUAGE plpgsql SECURITY DEFINER SET search_path = ''
AS $$
DECLARE
  principal uuid := app_private.sync_principal();
  ev app_data.feed_events%ROWTYPE;
  created_id uuid;
BEGIN
  IF selected_cheer IS NULL OR selected_cheer NOT IN ('great_going', 'study_together', 'keep_it_up') THEN
    RAISE EXCEPTION 'Unsupported quick cheer' USING ERRCODE = '22023';
  END IF;
  SELECT * INTO ev FROM app_data.feed_events WHERE id = target_event_id AND revoked_at IS NULL;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Feed event unavailable' USING ERRCODE = '42501';
  END IF;
  IF NOT EXISTS (
    SELECT 1 FROM app_data.memberships m
    WHERE m.group_id = ev.group_id AND m.user_id = principal AND m.status = 'active'
  ) OR EXISTS (
    SELECT 1 FROM app_data.blocks b WHERE b.blocker_id = principal AND b.blocked_id = ev.actor_id
  ) THEN
    RAISE EXCEPTION 'Forbidden cheer target' USING ERRCODE = '42501';
  END IF;

  INSERT INTO app_data.feed_cheers (event_id, sender_id, cheer_key)
  VALUES (target_event_id, principal, selected_cheer)
  RETURNING id INTO created_id;
  RETURN created_id;
END;
$$;

CREATE FUNCTION tally_api.group_create_challenge_v1(
  target_group_id uuid,
  target_tracker_id uuid,
  challenge_title text,
  target_amount numeric,
  starts_at timestamptz,
  ends_at timestamptz,
  only_timer boolean DEFAULT false,
  enable_ranking boolean DEFAULT false
)
RETURNS uuid
LANGUAGE plpgsql SECURITY DEFINER SET search_path = ''
AS $$
DECLARE
  principal uuid := app_private.sync_principal();
  created_id uuid;
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM app_data.memberships m
    WHERE m.group_id = target_group_id
      AND m.user_id = principal
      AND m.status = 'active'
      AND m.role IN ('owner', 'admin')
  ) THEN
    RAISE EXCEPTION 'Group organizer role required' USING ERRCODE = '42501';
  END IF;
  IF NOT EXISTS (
    SELECT 1 FROM app_data.trackers t
    WHERE t.id = target_tracker_id
      AND t.group_id = target_group_id
      AND t.scope = 'group'
      AND t.privacy_class = 'normal'
  ) THEN
    RAISE EXCEPTION 'Non-sensitive group tracker required' USING ERRCODE = '42501';
  END IF;
  IF challenge_title IS NULL OR btrim(challenge_title) = '' OR target_amount IS NULL OR target_amount <= 0
     OR starts_at IS NULL OR ends_at IS NULL OR ends_at <= starts_at THEN
    RAISE EXCEPTION 'Invalid challenge parameters' USING ERRCODE = '22023';
  END IF;

  INSERT INTO app_data.group_challenges (
    group_id, tracker_id, title, target_total, starts_at, ends_at, timer_only, show_ranking, created_by
  )
  VALUES (
    target_group_id, target_tracker_id, btrim(challenge_title), target_amount,
    starts_at, ends_at, coalesce(only_timer, false), coalesce(enable_ranking, false), principal
  )
  RETURNING id INTO created_id;

  INSERT INTO app_data.challenge_participants (challenge_id, user_id)
  VALUES (created_id, principal)
  ON CONFLICT DO NOTHING;

  RETURN created_id;
END;
$$;

CREATE FUNCTION tally_api.group_toggle_challenge_join_v1(
  target_challenge_id uuid
)
RETURNS boolean
LANGUAGE plpgsql SECURITY DEFINER SET search_path = ''
AS $$
DECLARE
  principal uuid := app_private.sync_principal();
  ch app_data.group_challenges%ROWTYPE;
BEGIN
  SELECT * INTO ch FROM app_data.group_challenges WHERE id = target_challenge_id;
  IF NOT FOUND OR NOT EXISTS (
    SELECT 1 FROM app_data.memberships m
    WHERE m.group_id = ch.group_id AND m.user_id = principal AND m.status = 'active'
  ) THEN
    RAISE EXCEPTION 'Challenge unavailable' USING ERRCODE = '42501';
  END IF;

  DELETE FROM app_data.challenge_participants
  WHERE challenge_id = target_challenge_id AND user_id = principal;
  IF FOUND THEN
    RETURN false;
  END IF;
  INSERT INTO app_data.challenge_participants (challenge_id, user_id)
  VALUES (target_challenge_id, principal);
  RETURN true;
END;
$$;

CREATE FUNCTION tally_api.group_block_member_v1(peer_id uuid, enabled boolean)
RETURNS void
LANGUAGE sql SECURITY DEFINER SET search_path = ''
AS $$
  SELECT app_private.set_user_block(peer_id, enabled);
$$;

CREATE FUNCTION tally_api.group_submit_report_v1(
  target_type text,
  target_id uuid,
  reason text,
  operation_id uuid
)
RETURNS uuid
LANGUAGE plpgsql SECURITY DEFINER SET search_path = ''
AS $$
DECLARE
  parsed_type app_private.report_target_type;
  parsed_reason app_private.report_reason;
BEGIN
  BEGIN
    parsed_type := target_type::app_private.report_target_type;
    parsed_reason := reason::app_private.report_reason;
  EXCEPTION WHEN invalid_text_representation THEN
    RAISE EXCEPTION 'Invalid report classification' USING ERRCODE = '22023';
  END;
  RETURN app_private.submit_report(parsed_type, target_id, parsed_reason, operation_id);
END;
$$;

REVOKE ALL ON FUNCTION
  tally_api.group_toggle_reaction_v1(uuid, text),
  tally_api.group_send_cheer_v1(uuid, text),
  tally_api.group_create_challenge_v1(uuid, uuid, text, numeric, timestamptz, timestamptz, boolean, boolean),
  tally_api.group_toggle_challenge_join_v1(uuid),
  tally_api.group_block_member_v1(uuid, boolean),
  tally_api.group_submit_report_v1(text, uuid, text, uuid)
FROM PUBLIC;

GRANT EXECUTE ON FUNCTION
  tally_api.group_toggle_reaction_v1(uuid, text),
  tally_api.group_send_cheer_v1(uuid, text),
  tally_api.group_create_challenge_v1(uuid, uuid, text, numeric, timestamptz, timestamptz, boolean, boolean),
  tally_api.group_toggle_challenge_join_v1(uuid),
  tally_api.group_block_member_v1(uuid, boolean),
  tally_api.group_submit_report_v1(text, uuid, text, uuid)
TO authenticated;

RESET ROLE;
REVOKE CREATE ON SCHEMA tally_api FROM tally_data_owner;
NOTIFY pgrst, 'reload schema';
COMMIT;
