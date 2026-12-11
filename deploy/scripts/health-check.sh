#!/usr/bin/env bash
set -euo pipefail

expected_version=${1:-}
attempts=${2:-12}
output=${3:-summary}
url="http://127.0.0.1:${HTTP_PORT:-80}/api/health"

for ((attempt = 1; attempt <= attempts; attempt++)); do
  if response=$(curl -fsS --noproxy '*' --max-time 5 "$url" 2>/dev/null) &&
    python3 -c '
import json
import sys

payload = json.load(sys.stdin)
expected = sys.argv[1]
version = payload.get("version")
if payload.get("status") != "healthy" or not version or (expected and version != expected):
    sys.exit(1)
print(version if sys.argv[2] == "version" else f"Healthy revision: {version}")
' "$expected_version" "$output" <<< "$response"; then
    exit 0
  fi
  if (( attempt < attempts )); then
    sleep 2
  fi
done

echo "Health check failed for $url (expected revision: ${expected_version:-any})" >&2
exit 1
