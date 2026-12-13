#!/usr/bin/env bash
set -euo pipefail

container=$1
output_dir=$2
psql_command=(psql -XqAt -v ON_ERROR_STOP=1 -U postgres -d postgres)

docker exec -i "$container" "${psql_command[@]}" <<'SQL'
BEGIN;
INSERT INTO auth.users (id)
VALUES ('00000000-0000-4000-8000-000000000901'),
       ('00000000-0000-4000-8000-000000000902'),
       ('00000000-0000-4000-8000-000000000903');
INSERT INTO app_data.profiles (id, display_name, tz, locale)
SELECT id, 'Concurrent invite fixture', 'UTC', 'en' FROM auth.users
WHERE id IN ('00000000-0000-4000-8000-000000000901',
             '00000000-0000-4000-8000-000000000902',
             '00000000-0000-4000-8000-000000000903');
INSERT INTO app_data.groups (id, owner_user_id, name, tz)
VALUES ('00000000-0000-4000-8000-000000000910', '00000000-0000-4000-8000-000000000901', 'Last invite slot', 'UTC');
INSERT INTO app_data.memberships (group_id, user_id, role)
VALUES ('00000000-0000-4000-8000-000000000910', '00000000-0000-4000-8000-000000000901', 'owner');
INSERT INTO app_private.invites (group_id, token_hash, expires_at, max_uses)
VALUES ('00000000-0000-4000-8000-000000000910', decode(repeat('fa', 32), 'hex'), now() + interval '1 hour', 1);
COMMIT;
SQL

claim() {
  local principal=$1 client=$2 pause=$3
  docker exec -i -e "PGAPPNAME=$client" "$container" "${psql_command[@]}" \
    -v "principal=$principal" -v "pause=$pause" <<'SQL'
\set VERBOSITY verbose
BEGIN;
SELECT set_config('request.jwt.claim.sub', :'principal', true),
       set_config('request.jwt.claims', json_build_object('sub', :'principal', 'role', 'authenticated')::text, true);
SELECT app_private.redeem_group_invite(decode(repeat('fa', 32), 'hex'));
SELECT pg_catalog.pg_sleep(:'pause'::numeric);
COMMIT;
SQL
}

wait_for_session() {
  local name=$1 predicate=$2
  local matches
  for ((attempt = 0; attempt < 30; attempt++)); do
    matches=$(docker exec -i "$container" "${psql_command[@]}" -v "name=$name" -v "predicate=$predicate" <<'SQL'
SELECT count(*) FROM pg_catalog.pg_stat_activity
WHERE application_name = :'name' AND state = 'active'
  AND (wait_event = :'predicate' OR wait_event_type = :'predicate');
SQL
)
    if [[ "$matches" == 1 ]]; then
      return 0
    fi
    sleep 0.1
  done
  printf 'Did not observe %s waiting on %s\n' "$name" "$predicate" >&2
  return 1
}

claim 00000000-0000-4000-8000-000000000902 tally-invite-first 6 > "$output_dir/invite-first.log" 2>&1 &
first_pid=$!
wait_for_session tally-invite-first PgSleep
claim 00000000-0000-4000-8000-000000000903 tally-invite-second 0 > "$output_dir/invite-second.log" 2>&1 &
second_pid=$!
wait_for_session tally-invite-second Lock
wait "$first_pid"
if wait "$second_pid" || ! grep -q 'ERROR:.*22023' "$output_dir/invite-second.log"; then
  printf '%s\n' 'The second contender did not receive an exhausted invite error.' >&2
  cat "$output_dir/invite-second.log" >&2
  exit 1
fi

outcome=$(docker exec "$container" "${psql_command[@]}" -c "
  SELECT i.uses, count(m.user_id)
  FROM app_private.invites i JOIN app_data.memberships m ON m.group_id = i.group_id
  WHERE i.group_id = '00000000-0000-4000-8000-000000000910'
    AND m.role = 'member' AND m.status = 'active'
  GROUP BY i.uses")
[[ "$outcome" == '1|1' ]]
printf '%s\n' 'Two concurrent invite claims produced one new member and one consumed use.'
