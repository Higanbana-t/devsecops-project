#!/usr/bin/env bash
set -euo pipefail

image_ref=${1:?Usage: deploy.sh IMAGE_REF [EXPECTED_VERSION]}
expected_version=${2:-}
cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../.."

export IMAGE_REF="$image_ref"
export COMPOSE_PROJECT_NAME="${COMPOSE_PROJECT_NAME:-deploy}"
compose=(docker compose -f deploy/docker-compose.yml)
rollback_image="devsecops-demo:rollback-$COMPOSE_PROJECT_NAME"

docker pull "$IMAGE_REF"
"${compose[@]}" pull nginx

previous_container=$("${compose[@]}" ps -q app)
previous_image=
previous_version=
if [[ -n "$previous_container" ]] &&
  previous_version=$(bash deploy/scripts/health-check.sh "" 3 version); then
  previous_image=$(docker inspect --format '{{.Image}}' "$previous_container")
  next_image=$(docker image inspect --format '{{.Id}}' "$IMAGE_REF")
  if [[ "$previous_image" == "$next_image" ]]; then
    if [[ -z "$expected_version" || "$previous_version" == "$expected_version" ]]; then
      echo "Requested image is already healthy: $previous_version."
      exit 0
    fi
    echo "Requested image is already running revision $previous_version, expected $expected_version." >&2
    exit 1
  fi
  docker image tag "$previous_image" "$rollback_image"
fi

if "${compose[@]}" up --detach --force-recreate --pull never --wait --wait-timeout 75 &&
  bash deploy/scripts/health-check.sh "$expected_version"; then
  exit 0
fi

echo "Deployment failed for $IMAGE_REF." >&2
if [[ -n "$previous_image" ]]; then
  if ! bash deploy/scripts/rollback.sh "$previous_version"; then
    echo "Automatic rollback failed. Inspect the Compose services." >&2
  fi
else
  echo "No healthy app was running before deployment. Stopping the failed stack." >&2
  "${compose[@]}" stop nginx app || echo "Could not stop the failed stack." >&2
fi
exit 1
