#!/usr/bin/env bash
# The specs that are still open: Status "draft" or "approved" on line 3
# (`Date: YYYY-MM-DD. Status: <word>`), and any spec without a valid word.
# The words: draft, approved, waiting, done, shelved, dropped.
# A waiting spec is stalled on CRAN, hardware, or the user: it is not open, and
# needs a line `Waits for: <what>, since YYYY-MM-DD` in its first eight lines
# (without it the spec is INVALID, and open).
# Only the plain files count: a spec in archive/ (rp pack) was closed when it
# was packed, and is read with rp unpack.
# Usage: bash .setup/scripts/spec-status.sh [count|waiting]
#   (none)   the open specs, then the counts
#   count    the counts only
#   waiting  the waiting specs, each with what it waits for
set -Eeuo pipefail

# RP_SRC: rProject, when rp runs this script from a copy
here="$(dirname "${BASH_SOURCE[0]}")"
specs="${RP_SRC:-${here}/../..}/.setup/ai/specs"
open=()
waiting=()
for f in "${specs}"/*.md; do
  [[ -f "${f}" ]] || continue
  line="$(sed -n '3p' "${f}")"
  if [[ "${line}" =~ ^Date:\ [0-9]{4}-[0-9]{2}-[0-9]{2}\.\ Status:\ (draft|approved|waiting|done|shelved|dropped)$ ]]; then
    word="${BASH_REMATCH[1]}"
    if [[ "${word}" == "waiting" ]]; then
      for_what="$(grep -m 1 -E '^Waits for: .+, since [0-9]{4}-[0-9]{2}-[0-9]{2}\.?$' \
        < <(sed -n '1,8p' "${f}") || true)"
      if [[ -n "${for_what}" ]]; then
        waiting+=("${f##*/}: ${for_what#Waits for: }")
        continue
      fi
      word="INVALID"
    fi
    [[ "${word}" == "draft" || "${word}" == "approved" || "${word}" == "INVALID" ]] || continue
  else
    word="INVALID"
  fi
  open+=("${word} ${f##*/}")
done
counts="specs open: ${#open[@]}"
[[ ${#waiting[@]} -eq 0 ]] || counts="${counts}; waiting: ${#waiting[@]}"
case "${1:-}" in
  count) ;;
  waiting) [[ ${#waiting[@]} -eq 0 ]] || printf '%s\n' "${waiting[@]}" ;;
  *) [[ ${#open[@]} -eq 0 ]] || printf '%s\n' "${open[@]}" | sort ;;
esac
echo "${counts}"
