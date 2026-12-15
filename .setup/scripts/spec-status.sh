#!/usr/bin/env bash
# The specs that are still open: Status "draft" or "approved" on line 3
# (`Date: YYYY-MM-DD. Status: <word>`), and any spec without a valid word.
# The words: draft, approved, done, shelved, dropped.
# Usage: bash .setup/scripts/spec-status.sh [count]
set -Eeuo pipefail

here="$(dirname "${BASH_SOURCE[0]}")"
specs="${here}/../ai/specs"
open=()
for f in "${specs}"/*.md; do
  line="$(sed -n '3p' "${f}")"
  if [[ "${line}" =~ ^Date:\ [0-9]{4}-[0-9]{2}-[0-9]{2}\.\ Status:\ (draft|approved|done|shelved|dropped)$ ]]; then
    word="${BASH_REMATCH[1]}"
    [[ "${word}" == "draft" || "${word}" == "approved" ]] || continue
  else
    word="INVALID"
  fi
  open+=("${word} ${f##*/}")
done
if [[ "${1:-}" == "count" ]]; then
  echo "specs open: ${#open[@]}"
else
  printf '%s\n' "${open[@]}" | sort
  echo "specs open: ${#open[@]}"
fi
