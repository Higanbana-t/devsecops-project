#!/usr/bin/env bash
set -euo pipefail

log=${1:?Usage: verify-zap-rules.sh BASELINE_LOG}

if ! grep -Eq '^Total of [1-9][0-9]* URLs?[[:space:]]*$' "$log"; then
  echo "::error::ZAP Baseline did not report a non-empty crawl." >&2
  exit 1
fi

missing=()
for rule in 10020 10021 10038 10049 10055 10063 90004; do
  if ! grep -Eq "^(PASS|WARN-NEW|WARN-INPROG|FAIL-NEW|FAIL-INPROG): .+ \[${rule}\]( x [0-9]+)?[[:space:]]*$" "$log"; then
    missing+=("$rule")
  fi
done

if (( ${#missing[@]} )); then
  echo "::error::Missing ZAP Baseline execution evidence for rule IDs: ${missing[*]}." >&2
  exit 1
fi
echo "ZAP Baseline logged results for all mandatory rules."
