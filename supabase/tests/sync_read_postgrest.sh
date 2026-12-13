#!/usr/bin/env bash
set -euo pipefail

db_container=$1
postgrest_image=postgrest/postgrest@sha256:c7cd7e265a85b05248abf53f4473fcec7e327c282d0bd0cf60f1551996d09fcf
rest_container=
trap 'if [[ -n "$rest_container" ]]; then docker rm --force "$rest_container" >/dev/null; fi' EXIT

db_password=$(openssl rand -hex 32)
docker exec -i "$db_container" psql -Xq -v ON_ERROR_STOP=1 -U supabase_admin -d postgres \
  -v "fixture_password=$db_password" <<'SQL'
ALTER ROLE authenticator PASSWORD :'fixture_password';
SQL
docker exec -i "$db_container" psql -Xq -v ON_ERROR_STOP=1 -U postgres -d postgres <<'SQL'
INSERT INTO auth.users (id)
VALUES ('00000000-0000-4000-8000-000000001401'), ('00000000-0000-4000-8000-000000001402');
INSERT INTO app_data.profiles (id, display_name, tz, locale)
VALUES ('00000000-0000-4000-8000-000000001401', 'HTTP fixture', 'UTC', 'en'),
       ('00000000-0000-4000-8000-000000001402', 'HTTP foreign fixture', 'UTC', 'en');
INSERT INTO app_data.trackers (id, scope, owner_user_id, name)
VALUES ('00000000-0000-4000-8000-000000001410', 'user', '00000000-0000-4000-8000-000000001401', 'HTTP tracker'),
       ('00000000-0000-4000-8000-000000001411', 'user', '00000000-0000-4000-8000-000000001402', 'Foreign tracker');
INSERT INTO app_data.metrics (id, tracker_id, key, kind, dimension_key)
VALUES ('00000000-0000-4000-8000-000000001420', '00000000-0000-4000-8000-000000001410', 'pages', 'number', 'pages'),
       ('00000000-0000-4000-8000-000000001421', '00000000-0000-4000-8000-000000001411', 'pages', 'number', 'pages');
INSERT INTO app_data.metric_revisions (tracker_id, metric_id, revision, kind, label)
VALUES ('00000000-0000-4000-8000-000000001410', '00000000-0000-4000-8000-000000001420', 1, 'number', 'Pages'),
       ('00000000-0000-4000-8000-000000001411', '00000000-0000-4000-8000-000000001421', 1, 'number', 'Pages');
INSERT INTO app_private.sync_deployment (channel) VALUES ('dev');
UPDATE app_private.app_config SET sync_enabled = true WHERE channel = 'dev';
SQL
PGRST_DB_URI="postgresql://authenticator:$db_password@127.0.0.1:5432/postgres"
PGRST_JWT_SECRET=$(openssl rand -hex 32)
export PGRST_DB_URI PGRST_JWT_SECRET
# DB and PostgREST share the verifier's disconnected namespace. Neither listens on a host port.
rest_container=$(docker run --detach --network "container:$db_container" \
  --env PGRST_DB_URI --env PGRST_JWT_SECRET --env PGRST_DB_SCHEMAS=tally_api \
  --env PGRST_DB_ANON_ROLE=anon --env PGRST_SERVER_HOST=127.0.0.1 --env PGRST_SERVER_PORT=3000 \
  "$postgrest_image")
unset PGRST_DB_URI db_password
ready=false
for ((attempt = 0; attempt < 40; attempt++)); do
  if docker exec "$db_container" curl --fail --silent --max-time 2 http://127.0.0.1:3000/ >/dev/null; then
    ready=true
    break
  fi
  sleep 0.25
done
if [[ "$ready" != true ]]; then
  printf '%s\n' 'PostgREST did not become ready on the isolated loopback interface.' >&2
  exit 1
fi

python3 - "$db_container" <<'PY'
import base64
from concurrent.futures import ThreadPoolExecutor
import hashlib
import hmac
import json
import os
import subprocess
import sys
import time

container = sys.argv[1]


def encoded(value):
    return base64.urlsafe_b64encode(value).rstrip(b'=')


def token(principal):
    claims = {'sub': principal, 'role': 'authenticated', 'exp': int(time.time()) + 120}
    parts = [encoded(b'{"alg":"HS256","typ":"JWT"}'), encoded(json.dumps(claims).encode())]
    signature = hmac.new(os.environ['PGRST_JWT_SECRET'].encode(), b'.'.join(parts), hashlib.sha256).digest()
    return b'.'.join(parts + [encoded(signature)]).decode()


def rpc(name, body, principal=None, schema='tally_api'):
    command = ['docker', 'exec', '-i', container, 'curl', '-sS', '--max-time', '5', '-i',
               '-X', 'POST', f'http://127.0.0.1:3000/rpc/{name}',
               '-H', 'Content-Type: application/json', '-H', f'Content-Profile: {schema}',
               '--data-binary', '@-']
    if principal:
        command.extend(['-H', 'Authorization: Bearer ' + token(principal)])
    response = subprocess.check_output(command, input=json.dumps(body).encode()).decode()
    raw_header, raw_body = response.split('\r\n\r\n', 1)
    status = int(raw_header.splitlines()[0].split()[1])
    headers = {k.lower(): v.strip() for k, v in
               (line.split(':', 1) for line in raw_header.splitlines()[1:])}
    return status, headers, json.loads(raw_body) if raw_body.strip() else None


actor = '00000000-0000-4000-8000-000000001401'
foreign = '00000000-0000-4000-8000-000000001402'
device = {'device_id': '00000000-0000-4000-8000-000000001403'}
status, _, _ = rpc('sync_register_device_v1', device)
assert status == 401, f'anonymous registration returned {status}'
status, _, problem = rpc('sync_register_device_v1', device, actor)
assert status in (200, 204), f'authenticated registration returned {status}: {problem}'
status, headers, snapshot = rpc('sync_begin_snapshot_v1', device, actor)
assert status == 200 and headers.get('cache-control') == 'private, no-store', f'snapshot returned {status}'
scope = {**device, 'snapshot_id': snapshot['snapshot_id']}
status, headers, page = rpc('sync_snapshot_page_v1', scope, actor)
assert status == 200 and headers.get('cache-control') == 'private, no-store', f'page returned {status}'
assert [item['record']['id'] for item in page['items']] == ['00000000-0000-4000-8000-000000001410']
status, _, page = rpc('sync_pull_v1', {**device, 'cursor_value': page['tail_cursor']}, actor)
assert status == 200 and page['changes'] == [], f'pull returned {status}'
status, _, _ = rpc('sync_register_device_v1', device, foreign)
assert status in (200, 204), f'foreign registration returned {status}'
status, _, _ = rpc('sync_snapshot_page_v1', scope, foreign)
assert status == 404, f'foreign snapshot returned {status}'
status, _, _ = rpc('read_sync_change_page', {**device, 'after_seq': 0, 'page_size': 1}, actor, schema='app_private')
assert status == 406, f'private schema request returned {status}'
def fixture_uuid(number):
    return f'00000000-0000-4000-8000-{number:012d}'


def entry_mutation(index):
    return {
        'mutation_id': fixture_uuid(2000 + index), 'base_revision': '0', 'depends_on': [],
        'entity_type': 'entry', 'operation': 'upsert', 'record': {
            'id': fixture_uuid(3000 + index), 'tracker_id': fixture_uuid(1410),
            'occurred_at': '2026-12-09T12:00:00Z', 'timezone': 'UTC',
            'utc_offset_minutes': 0, 'local_date': '2026-12-09', 'capture_mode': 'manual',
            'values': [{'type': 'number', 'metric_id': fixture_uuid(1420),
                        'value': '0.123' if index == 73 else '1'}],
        },
    }


first_batch = {**device, 'mutations': [entry_mutation(i) for i in range(50)]}
second_batch = {**device, 'mutations': [entry_mutation(i) for i in range(50, 100)]}
status, headers, first_ack = rpc('sync_push_entries_v1', first_batch, actor)
assert status == 200 and headers.get('cache-control') == 'private, no-store', f'push returned {status}'
assert len(first_ack['results']) == 50 and all(item['status'] == 'applied' for item in first_ack['results'])
status, _, _ = rpc('sync_push_entries_v1', second_batch, actor)
assert status == 200, f'second push returned {status}'
status, _, retry = rpc('sync_push_entries_v1', second_batch, actor)
assert status == 200 and len(retry['results']) == 50, f'replayed push returned {status}'
rejected = [item for item in retry['results'] if item['status'] != 'applied']
assert len(rejected) == 1 and rejected[0]['mutation_id'] == fixture_uuid(2073)
assert rejected[0]['code'] == 'validation_failed'
status, _, movement = rpc('sync_pull_v1', {**device, 'cursor_value': page['next_cursor']}, actor)
assert status == 200 and len(movement['changes']) == 99, f'pull after retry returned {status}'
assert not movement['has_more']
assert {item['value']['record']['id'] for item in movement['changes']} == {
    fixture_uuid(3000 + i) for i in range(100) if i != 73
}
print('PostgREST HTTP verified 99 writes, one rejected item and a batch replay without duplicates.')
second_device = {'device_id': fixture_uuid(1404)}
status, _, _ = rpc('sync_register_device_v1', second_device, actor)
assert status in (200, 204), f'second device registration returned {status}'


def edit_from_device(index, source):
    patch = entry_mutation(0)
    patch['mutation_id'] = fixture_uuid(2200 + index)
    patch['base_revision'] = '1'
    patch['record']['values'][0]['value'] = str(index + 10)
    code, _, response = rpc('sync_push_entries_v1', {**source, 'mutations': [patch]}, actor)
    assert code == 200, f'concurrent edit returned {code}'
    return response['results'][0]


with ThreadPoolExecutor(max_workers=2) as pool:
    futures = [pool.submit(edit_from_device, index, source)
               for index, source in enumerate([device, second_device])]
    edits = {result['status']: result for result in (future.result() for future in futures)}
assert set(edits) == {'applied', 'conflict'}
assert edits['applied']['revision'] == edits['conflict']['current_revision'] == '2'
status, _, after_edit = rpc('sync_pull_v1', {**device, 'cursor_value': movement['next_cursor']}, actor)
assert status == 200 and len(after_edit['changes']) == 1, f'paging after competing edits returned {status}'
assert after_edit['changes'][0]['value']['revision'] == '2'
print('PostgREST accepted one of two same-base edits across two device registrations.')

status, _, _ = rpc('sync_revoke_device_v1', device, actor)
assert status in (200, 204), f'device revocation returned {status}'
status, _, _ = rpc('sync_pull_v1', {**device, 'cursor_value': page['next_cursor']}, actor)
assert status == 403, f'revoked device request returned {status}'
print('PostgREST HTTP verified authenticated recovery, account isolation, no-store and revocation.')
PY
