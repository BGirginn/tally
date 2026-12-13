#!/usr/bin/env bash
set -euo pipefail

container=$1
output_dir=$2
sql=(psql -XqAt -v ON_ERROR_STOP=1 -U postgres -d postgres)

docker exec -i "$container" "${sql[@]}" <<'SQL'
BEGIN;
INSERT INTO auth.users (id) VALUES ('00000000-0000-4000-8000-000000000881');
INSERT INTO app_data.profiles (id, display_name, tz, locale)
VALUES ('00000000-0000-4000-8000-000000000881', 'Concurrent sync fixture', 'UTC', 'en');
SET LOCAL request.jwt.claim.sub = '00000000-0000-4000-8000-000000000881';
SET LOCAL request.jwt.claims = '{"sub":"00000000-0000-4000-8000-000000000881","role":"authenticated"}';
SELECT app_private.register_sync_device('00000000-0000-4000-8000-000000000882');
SELECT app_private.register_sync_device('00000000-0000-4000-8000-000000000883');
COMMIT;
SQL

# Feed the first psql process through a FIFO so the harness controls commit.
fifo="$output_dir/sync-first-input"
mkfifo "$fifo"
docker exec -i -e PGAPPNAME=tally-sync-first "$container" "${sql[@]}" < "$fifo" > "$output_dir/sync-first.log" 2>&1 &
first_pid=$!
exec 3>"$fifo"
trap 'exec 3>&-' EXIT
cat >&3 <<'SQL'
BEGIN;
SET LOCAL request.jwt.claim.sub = '00000000-0000-4000-8000-000000000881';
SET LOCAL request.jwt.claims = '{"sub":"00000000-0000-4000-8000-000000000881","role":"authenticated"}';
SELECT app_private.sync_mutation_receipt('00000000-0000-4000-8000-000000000882',
  '00000000-0000-4000-8000-000000000884', '{"record":1}');
SELECT app_private.append_sync_entity_change('entry', '00000000-0000-4000-8000-000000000885', 'upsert', 1);
SELECT app_private.record_sync_receipt('00000000-0000-4000-8000-000000000882',
  '00000000-0000-4000-8000-000000000884', '{"record":1}', 'applied',
  '00000000-0000-4000-8000-000000000885', 1, NULL);
SQL

wait_for_session() {
  local name=$1 state=$2 event=$3
  local found
  for ((attempt = 0; attempt < 40; attempt++)); do
    found=$(docker exec -i "$container" "${sql[@]}" -v "name=$name" -v "state=$state" -v "event=$event" <<'SQL'
SELECT count(*) FROM pg_stat_activity WHERE application_name = :'name'
  AND state = :'state' AND wait_event_type = :'event';
SQL
)
    if [[ "$found" == 1 ]]; then
      return
    fi
    sleep 0.1
  done
  printf 'Did not observe %s in %s/%s\n' "$name" "$state" "$event" >&2
  return 1
}
wait_for_session tally-sync-first 'idle in transaction' Client

docker exec -i -e PGAPPNAME=tally-sync-second "$container" "${sql[@]}" > "$output_dir/sync-second.log" 2>&1 <<'SQL' &
BEGIN;
SET LOCAL request.jwt.claim.sub = '00000000-0000-4000-8000-000000000881';
SET LOCAL request.jwt.claims = '{"sub":"00000000-0000-4000-8000-000000000881","role":"authenticated"}';
SELECT app_private.sync_mutation_receipt('00000000-0000-4000-8000-000000000883',
  '00000000-0000-4000-8000-000000000884', '{"record":1.0}')->>'revision';
SELECT app_private.append_sync_entity_change('entry', '00000000-0000-4000-8000-000000000886', 'upsert', 1);
COMMIT;
SQL
second_pid=$!
wait_for_session tally-sync-second active Lock

read_page() {
  docker exec -i "$container" "${sql[@]}" <<'SQL'
BEGIN;
SET LOCAL request.jwt.claim.sub = '00000000-0000-4000-8000-000000000881';
SET LOCAL request.jwt.claims = '{"sub":"00000000-0000-4000-8000-000000000881","role":"authenticated"}';
SELECT concat_ws('|', page->>'next_seq', page->>'high_seq', jsonb_array_length(page->'changes'))
FROM (SELECT app_private.read_sync_change_page('00000000-0000-4000-8000-000000000883', 0, 200) page) p;
COMMIT;
SQL
}
before=$(read_page)
if [[ "$before" != '0|0|0' ]]; then
  printf 'Unexpected pre-commit pull page: %s\n' "$before" >&2
  exit 1
fi
printf 'COMMIT;\n' >&3
exec 3>&-
wait "$first_pid"
wait "$second_pid"

after=$(read_page)
replay=$(cat "$output_dir/sync-second.log")
if [[ "$after" != '2|2|2' || "$replay" != $'1\n2' ]]; then
  printf 'Unexpected committed pull page or replay result: %s / %s\n' "$after" "$replay" >&2
  exit 1
fi
printf '%s\n' 'Concurrent sync preserved commit order and replayed the first durable receipt.'
