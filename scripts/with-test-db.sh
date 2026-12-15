#!/usr/bin/env bash
# Runs a command against a throwaway Postgres made for this run alone, then deletes it.
#   scripts/with-test-db.sh <command...>
# The server lives in memory with durability off, which is safe only because
# nothing else uses it. It listens on 127.0.0.1 alone, on a free port.
set -uo pipefail
cd "$(git rev-parse --show-toplevel)" || exit 1
source scripts/lib.sh

password=$(LC_ALL=C tr -dc 'A-Za-z0-9' < <(head -c 300 /dev/urandom) | head -c 32)
container=$(docker run --detach --rm --label honeypot-cheerios=test-db \
  --env POSTGRES_USER=portal --env POSTGRES_DB=portal --env POSTGRES_PASSWORD="$password" \
  --publish 127.0.0.1::5432 --tmpfs /var/lib/postgresql \
  "$postgres_image" -c fsync=off -c full_page_writes=off -c synchronous_commit=off) || {
  echo "with-test-db: could not start Postgres in Docker." >&2
  exit 1
}
trap 'docker stop --time 1 "$container" >/dev/null 2>&1' EXIT

ready=0
for _ in $(seq 100); do
  if docker exec "$container" pg_isready --quiet --username portal --host 127.0.0.1; then
    ready=1
    break
  fi
  sleep 0.1
done
if [ "$ready" -ne 1 ]; then
  echo "with-test-db: Postgres did not become ready." >&2
  exit 1
fi

port=$(docker port "$container" 5432/tcp | head -n 1)
POSTGRES_HOST=127.0.0.1 POSTGRES_PORT=${port##*:} POSTGRES_DB=portal POSTGRES_USER=portal \
  POSTGRES_PASSWORD="$password" "$@"
