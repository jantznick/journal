#!/usr/bin/env bash
# Checks that the Compose files keep safe defaults. Needs docker compose and jq.
set -euo pipefail
cd "$(dirname "$0")/.."

fail() {
  echo "FAIL: $*" >&2
  exit 1
}

# Ignore the caller's .env and exported settings, so only the files are tested.
# No -f by default, so a file Compose loads automatically is checked too.
compose() {
  env -i PATH="$PATH" HOME="$HOME" "${vars[@]}" \
    docker compose --env-file /dev/null "$@" 2>&1
}

# Each required setting must stop Compose, with a message naming it.
both=(POSTGRES_PASSWORD=check-password SESSION_SECRET=check-secret)
for name in POSTGRES_PASSWORD SESSION_SECRET; do
  vars=()
  for pair in "${both[@]}"; do
    [[ $pair == "$name="* ]] || vars+=("$pair")
  done
  if out=$(compose config); then
    fail "Compose starts without $name; it must not have a default"
  fi
  [[ $out == *"Set $name"* ]] || fail "unexpected error without $name: $out"
done

vars=("${both[@]}")
config=$(compose config --format json) || fail "$config"

# Only the web frontend may publish a port.
published=$(jq -r '.services | to_entries[]
  | select(.key != "frontend" and ((.value.ports // []) | length > 0)) | .key' <<<"$config")
[[ -z $published ]] || fail "only the frontend may publish a port, but so does: $published"

# The development file may publish the database on this machine only.
config=$(compose -f docker-compose.yml -f docker-compose.dev.yml config --format json) || fail "$config"
jq -e '.services.postgres.ports | length > 0 and all(.host_ip == "127.0.0.1")' <<<"$config" >/dev/null ||
  fail "docker-compose.dev.yml must bind the database to 127.0.0.1"

# The backend must not fall back to a built-in secret.
if grep -rnE "(SESSION_SECRET|DATABASE_URL)[^|?]*(\|\||\?\?)" backend --include='*.js' --exclude-dir=node_modules; then
  fail "the backend must not have a default for a required secret"
fi

echo "OK: Compose defaults are safe"
