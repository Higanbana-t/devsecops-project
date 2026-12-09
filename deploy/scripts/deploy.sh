#!/usr/bin/env bash
set -e

IMAGE_NAME=$1
echo ">>> Deploying image: ${IMAGE_NAME}:latest"

# Lưu lại tag bản cũ để rollback nếu cần
if docker image inspect "${IMAGE_NAME}:latest" >/dev/null 2>&1; then
  docker tag "${IMAGE_NAME}:latest" "${IMAGE_NAME}:previous" || true
fi

docker pull "${IMAGE_NAME}:latest"
IMAGE_NAME="${IMAGE_NAME}" docker compose -f deploy/docker-compose.yml up -d --force-recreate

echo ">>> Checking health..."
sleep 3
curl -fsS http://localhost/api/health
echo ">>> Deploy thành công!"