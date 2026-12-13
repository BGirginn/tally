#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")"
image=public.ecr.aws/supabase/postgres@sha256:1fe65f6411963e7aee04b9bbf4dbec784879cf179e447ca54b040454bb01e6a7
work=$(mktemp -d)
container=
cleanup() {
  if [[ -n "$container" ]]; then
    docker rm --force --volumes "$container" >/dev/null
  fi
  rm -r "$work"
}
trap cleanup EXIT

# Use Docker exec over the Unix socket. No port or host directory is shared.
POSTGRES_PASSWORD=$(openssl rand -hex 32)
export POSTGRES_PASSWORD
container=$(docker run --detach --network none --env POSTGRES_PASSWORD "$image")
unset POSTGRES_PASSWORD
ready=false
for ((attempt = 0; attempt < 90; attempt++)); do
  if docker exec "$container" pg_isready -h 127.0.0.1 -U postgres -d postgres >/dev/null &&
    [[ $(docker exec "$container" psql -XAt -U postgres -d postgres -c "SELECT to_regclass('auth.users')") == auth.users ]]; then
    ready=true
    break
  fi
  sleep 2
done
if [[ "$ready" != true ]]; then
  docker logs --tail 60 "$container" >&2
  exit 1
fi

# The stock image starts cron and pg_net workers against postgres. Quiesce
# the untouched source database in this disposable container before cloning.
docker exec -i "$container" psql -Xq -v ON_ERROR_STOP=1 -U supabase_admin -d template1 <<'SQL'
ALTER DATABASE postgres WITH ALLOW_CONNECTIONS false;
SELECT pg_catalog.pg_terminate_backend(pid, 5000)
FROM pg_catalog.pg_stat_activity WHERE datname = 'postgres';
CREATE DATABASE tally_replay OWNER postgres TEMPLATE postgres;
ALTER DATABASE postgres WITH ALLOW_CONNECTIONS true;
SQL
mkdir "$work/first" "$work/replay"
for database in postgres tally_replay; do
  if [[ "$database" == postgres ]]; then
    output="$work/first"
  else
    output="$work/replay"
  fi
  for migration in migrations/*.sql; do
    docker exec -i "$container" psql -Xq -v ON_ERROR_STOP=1 -U postgres -d "$database" < "$migration"
  done
  docker exec -i "$container" psql -Xq -v ON_ERROR_STOP=1 -U postgres -d "$database" < seed.sql
  for test_file in tests/*.sql; do
    docker exec -i "$container" psql -XqAt -v ON_ERROR_STOP=1 -U postgres -d "$database" \
      < "$test_file" > "$output/$(basename "$test_file").tap"
  done
  sed '/^-- LOAD_POLICIES/r storage/policies.sql' storage/verify.sql |
    sed 's/storage\./storage_fixture./g' |
    docker exec -i "$container" psql -XqAt -v ON_ERROR_STOP=1 -U postgres -d "$database" \
      > "$output/storage.tap"
  if [[ "$database" == postgres ]]; then
    docker exec -i "$container" psql -Xq -v ON_ERROR_STOP=1 -U postgres -d postgres \
      < tests/retention_cron.psql
  fi
  prove --exec cat "$output"/*.tap

  docker exec "$container" pg_dump -U postgres --schema-only --restrict-key=tallyreplay \
    --schema=app_data --schema=app_private --schema=tally_api "$database" > "$output/schema.sql"
done
diff -u "$work/first/schema.sql" "$work/replay/schema.sql"
printf '%s\n' 'Schema replay matched with persistent cluster roles.'
bash tests/concurrent_invite.sh "$container" "$work"
bash tests/concurrent_sync.sh "$container" "$work"
if [[ "${TALLY_TEST_POSTGREST:-0}" == 1 ]]; then
  bash tests/sync_read_postgrest.sh "$container"
fi
