#!/usr/bin/env bash
set -e

IMAGE_NAME=$1
echo ">>> Rolling back to ${IMAGE_NAME}:previous"

docker tag "${IMAGE_NAME}:previous" "${IMAGE_NAME}:latest"
IMAGE_NAME="${IMAGE_NAME}" docker compose -f deploy/docker-compose.yml up -d --force-recreate
echo ">>> Rollback hoàn tất!"