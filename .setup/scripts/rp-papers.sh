#!/usr/bin/env bash
# the variables come from rp-common.sh, which CI's ShellCheck does not follow
# shellcheck disable=SC1091,SC2154
# The papers block of "rp start": the first three rows of table 1 of
# man-status's dashboard, and the dates within 30 days (or overdue). The days
# are counted from the due date, never copied from the dashboard. Read-only.
# Usage: bash .verify/.setup/scripts/rp papers
#   DASHBOARD  default <work>/man-status/generated/dashboard.md
#   TODAY      default today (YYYY-MM-DD)
set -Eeuo pipefail

# shellcheck source=rp-common.sh
source "$(dirname "${BASH_SOURCE[0]}")/rp-common.sh"

dashboard="${DASHBOARD:-${work}/man-status/generated/dashboard.md}"
today="${TODAY:-$(date +%F)}"

# days from today to a date; noon, so that a clock change does not matter
days_to() {
  echo $((($(date -d "$1 12:00 UTC" +%s) - $(date -d "${today} 12:00 UTC" +%s)) / 86400))
}

if [[ ! -f "${dashboard}" ]]; then
  echo "no dashboard: ${dashboard}"
  exit 0
fi

made="$(sed -n '1s/.*generated \([0-9-]\{10\}\).*/\1/p' "${dashboard}")"
if [[ -z "${made}" ]]; then
  echo "WARNING: the dashboard has no date: ${dashboard}"
else
  age=$((-$(days_to "${made}")))
  echo "dashboard of ${made}"
  if [[ ${age} -gt 3 ]]; then
    echo "WARNING: the dashboard is ${age} days old: make all in man-status"
  fi
fi

# the dates first: a near one opens the report
while IFS='|' read -r _ due name kind _; do
  due="${due// /}"
  [[ "${due}" =~ ^[0-9]{4}-[0-9]{2}-[0-9]{2}$ ]] || continue
  left="$(days_to "${due}")"
  [[ ${left} -le 30 ]] || continue
  label="due"
  [[ ${left} -gt 14 ]] || label="DUE SOON"
  [[ ${left} -ge 0 ]] || label="OVERDUE"
  echo "${label}: ${name// /} ${due} (${left} days, ${kind// /})"
done < <(sed -n '/^## Dates ahead/,/^## [^D]/p' "${dashboard}" | sort)

# rank, project, and next action; not "why", which holds the old day counts
sed -n '/^## 1\./,/^## [^1]/p' "${dashboard}" |
  awk -F' *[|] *' '$2 ~ /^[1-3]$/ {
    text = $5
    if (length(text) > 150) text = substr(text, 1, 147) "..."
    print $2 ". " $3 ": " text
  }'
