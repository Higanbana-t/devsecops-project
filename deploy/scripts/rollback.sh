#!/usr/bin/env bash
set -euo pipefail

expected_version=${1:-}
cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../.."
export COMPOSE_PROJECT_NAME="${COMPOSE_PROJECT_NAME:-deploy}"
export IMAGE_REF="devsecops-demo:rollback-$COMPOSE_PROJECT_NAME"
compose=(docker compose -f deploy/docker-compose.yml)

if ! docker image inspect "$IMAGE_REF" >/dev/null 2>&1; then
  echo "No rollback image exists on this host." >&2
  exit 1
fi

"${compose[@]}" up --detach --force-recreate --pull never --wait --wait-timeout 75
bash deploy/scripts/health-check.sh "$expected_version"
