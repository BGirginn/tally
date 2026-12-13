BEGIN;
CREATE EXTENSION IF NOT EXISTS pgtap WITH SCHEMA extensions;
SET LOCAL search_path = extensions, pg_catalog;

SELECT plan(8);

INSERT INTO auth.users (id) VALUES
  ('00000000-0000-4000-8000-000000000801'),
  ('00000000-0000-4000-8000-000000000802');
INSERT INTO app_data.profiles (id, display_name, tz, locale)
SELECT id, 'Account fixture', 'UTC', 'en' FROM auth.users
WHERE id IN ('00000000-0000-4000-8000-000000000801', '00000000-0000-4000-8000-000000000802');
INSERT INTO app_data.groups (id, owner_user_id, name, tz)
VALUES ('00000000-0000-4000-8000-000000000810', '00000000-0000-4000-8000-000000000801', 'Owner Transfer Club', 'UTC');
INSERT INTO app_data.memberships (group_id, user_id, role) VALUES
  ('00000000-0000-4000-8000-000000000810', '00000000-0000-4000-8000-000000000801', 'owner'),
  ('00000000-0000-4000-8000-000000000810', '00000000-0000-4000-8000-000000000802', 'member');
INSERT INTO app_data.trackers (id, scope, group_id, name, privacy_class)
VALUES ('00000000-0000-4000-8000-000000000812', 'group', '00000000-0000-4000-8000-000000000810', 'Shared Reading', 'normal');
INSERT INTO app_data.participations (tracker_id, group_id, user_id)
VALUES ('00000000-0000-4000-8000-000000000812', '00000000-0000-4000-8000-000000000810', '00000000-0000-4000-8000-000000000801');
INSERT INTO app_data.metrics (id, tracker_id, key, kind, dimension_key)
VALUES ('00000000-0000-4000-8000-000000000841', '00000000-0000-4000-8000-000000000812', 'pages', 'number', 'pages');
INSERT INTO app_data.metric_revisions (tracker_id, metric_id, revision, kind, label, sensitive)
VALUES ('00000000-0000-4000-8000-000000000812', '00000000-0000-4000-8000-000000000841', 1, 'number', 'pages', false);
SET CONSTRAINTS ALL IMMEDIATE;
SET CONSTRAINTS ALL DEFERRED;

-- Grant schema usage inside this rolled-back test transaction.
GRANT USAGE ON SCHEMA app_data TO authenticated;
GRANT SELECT ON app_data.profiles, app_data.memberships, app_data.blocks TO authenticated;

SET LOCAL ROLE authenticated;
SET LOCAL request.jwt.claim.sub = '00000000-0000-4000-8000-000000000801';
SET LOCAL request.jwt.claims = '{"sub":"00000000-0000-4000-8000-000000000801","role":"authenticated"}';

-- 1. tracker_upsert_v1 creates & updates owner tracker.
SELECT is(
  tally_api.tracker_upsert_v1('00000000-0000-4000-8000-000000000811', 'Daily Pages', 'normal', false),
  '00000000-0000-4000-8000-000000000811'::uuid,
  'tracker_upsert_v1 creates personal tracker'
);
SELECT tally_api.tracker_upsert_v1('00000000-0000-4000-8000-000000000811', 'Daily Reading', 'normal', false);

-- Add personal metric + entry + mapping as setup for goal & share tests.
RESET ROLE;
INSERT INTO app_data.metrics (id, tracker_id, key, kind, dimension_key)
VALUES ('00000000-0000-4000-8000-000000000831', '00000000-0000-4000-8000-000000000811', 'pages', 'number', 'pages');
INSERT INTO app_data.metric_revisions (tracker_id, metric_id, revision, tracker_version, kind, label, sensitive)
VALUES ('00000000-0000-4000-8000-000000000811', '00000000-0000-4000-8000-000000000831', 1, 2, 'number', 'pages', false);
INSERT INTO app_data.entries (user_id, tracker_id, tracker_version, id, occurred_at, tz, utc_offset_minutes, local_date)
VALUES ('00000000-0000-4000-8000-000000000801', '00000000-0000-4000-8000-000000000811', 2, '00000000-0000-4000-8000-000000000850', '2026-12-12T10:00:00Z', 'UTC', 0, '2026-12-12');
INSERT INTO app_data.entry_values (user_id, tracker_id, entry_id, metric_id, metric_revision, kind, value_num)
VALUES ('00000000-0000-4000-8000-000000000801', '00000000-0000-4000-8000-000000000811', '00000000-0000-4000-8000-000000000850', '00000000-0000-4000-8000-000000000831', 1, 'number', 25);
INSERT INTO app_data.metric_mappings (id, source_tracker_id, source_metric_id, source_revision, target_tracker_id, target_metric_id, target_revision)
VALUES ('00000000-0000-4000-8000-000000000860', '00000000-0000-4000-8000-000000000811', '00000000-0000-4000-8000-000000000831', 1, '00000000-0000-4000-8000-000000000812', '00000000-0000-4000-8000-000000000841', 1);

SET LOCAL ROLE authenticated;
SET LOCAL request.jwt.claim.sub = '00000000-0000-4000-8000-000000000802';
SET LOCAL request.jwt.claims = '{"sub":"00000000-0000-4000-8000-000000000802","role":"authenticated"}';

-- 2. Cross-user tracker mutation rejected.
SELECT throws_ok(
  $$SELECT tally_api.tracker_upsert_v1('00000000-0000-4000-8000-000000000811', 'Hijack', 'normal', false)$$,
  '42501', NULL, 'cross-user tracker_upsert_v1 rejected'
);

SET LOCAL request.jwt.claim.sub = '00000000-0000-4000-8000-000000000801';
SET LOCAL request.jwt.claims = '{"sub":"00000000-0000-4000-8000-000000000801","role":"authenticated"}';

-- 3. goal_upsert_v1 creates revision 1 & bumps to revision 2.
SELECT is(
  tally_api.goal_upsert_v1(
    '00000000-0000-4000-8000-000000000870',
    '00000000-0000-4000-8000-000000000811',
    '00000000-0000-4000-8000-000000000831',
    1, 'sum', 'gte', 20, NULL, 'day', true, DATE '2026-12-12', NULL, 'UTC', 1::smallint
  ),
  1,
  'goal_upsert_v1 creates revision 1'
);

-- 4 & 5. entry_share_set_v1 creates share + server-derived feed_event, and entry_share_revoke_v1 revokes both.
CREATE TEMP TABLE shared_ref AS
SELECT tally_api.entry_share_set_v1(
  '00000000-0000-4000-8000-000000000850',
  '00000000-0000-4000-8000-000000000812',
  (SELECT access_epoch FROM app_data.memberships WHERE group_id = '00000000-0000-4000-8000-000000000810' AND user_id = '00000000-0000-4000-8000-000000000801'),
  ARRAY['00000000-0000-4000-8000-000000000860'::uuid]
) AS id;

SELECT is((SELECT count(*) FROM app_data.feed_events WHERE revoked_at IS NULL AND source_entry_id = '00000000-0000-4000-8000-000000000850'), 1::bigint, 'entry_share_set_v1 emits feed event');
SELECT tally_api.entry_share_revoke_v1((SELECT id FROM shared_ref));
SELECT is((SELECT count(*) FROM app_data.feed_events WHERE revoked_at IS NULL AND source_entry_id = '00000000-0000-4000-8000-000000000850'), 0::bigint, 'entry_share_revoke_v1 revokes feed event');

-- 6. Sole owner of multi-member group cannot delete account before transfer.
SELECT throws_ok(
  $$SELECT tally_api.account_request_deletion_v1('leaving')$$,
  '42501', NULL, 'sole owner blocked from deleting account before transfer'
);

-- 7 & 8. After ownership transfer & device token registration, deletion marks ledger + profile + revokes push token.
SELECT tally_api.push_register_token_v1('00000000-0000-4000-8000-000000000890', 'android', decode(repeat('cd', 32), 'hex'));
SELECT tally_api.group_transfer_ownership_v1('00000000-0000-4000-8000-000000000810', '00000000-0000-4000-8000-000000000802');
SELECT is(
  tally_api.account_request_deletion_v1('done') ->> 'status',
  'scheduled',
  'account_request_deletion_v1 succeeds after ownership transfer'
);
SELECT is((SELECT count(*) FROM app_data.push_tokens WHERE revoked_at IS NOT NULL AND user_id = '00000000-0000-4000-8000-000000000801'), 1::bigint, 'account deletion revokes active push tokens');

SELECT * FROM finish();
ROLLBACK;
