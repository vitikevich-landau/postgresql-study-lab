#!/usr/bin/env bash
set -euo pipefail

fail() {
    local status=$1
    printf '%s\n' "$2" >&2
    exit "$status"
}

CDPATH='' cd -- "$(dirname -- "${BASH_SOURCE[0]}")" || fail "$?" 'Cannot open the lab directory.'

command -v docker >/dev/null ||
    fail 1 'Docker is required. Install Docker and start its engine before launching the lab.'
docker compose version >/dev/null 2>&1 ||
    fail "$?" 'Docker Compose v2 is required. Install the Docker Compose plugin and try again.'
docker info --format '{{.ServerVersion}}' >/dev/null ||
    fail "$?" 'Start Docker, check that your user can access it, then try again.'

printf '%s\n' 'Preparing the lab files. The first run may download images and database dumps.'
docker compose run --rm --no-deps prepare ||
    fail "$?" 'Preparation failed. See the Docker output above.'

printf '%s\n' 'Starting PostgreSQL and pgAdmin and waiting for them to be ready.'
docker compose up -d --wait --wait-timeout 1800 sql-postgres-16 sql-postgres-18 sql-pgadmin ||
    fail "$?" 'Startup failed. See the Docker output above.'

pgadmin_address=$(docker compose port sql-pgadmin 80) ||
    fail "$?" 'Docker did not report a published pgAdmin address.'
[[ -n $pgadmin_address ]] || fail 1 'Docker did not report a published pgAdmin address.'

url="http://$pgadmin_address"
printf 'pgAdmin is ready at %s\n' "$url"
if [[ ${LAB_NO_BROWSER:-} != 1 && ( -n ${DISPLAY:-} || -n ${WAYLAND_DISPLAY:-} ) ]] &&
    command -v xdg-open >/dev/null; then
    xdg-open "$url" >/dev/null 2>&1 &
fi
