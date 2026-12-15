#!/usr/bin/env bash
# the variables come from rp-common.sh, which CI's ShellCheck does not follow
# shellcheck disable=SC1091,SC2154
# The "start" report of a session: pull .verify, the last status of the
# detached runs, the handoff, the to-do list, and the repository status of
# the handoff's projects. It changes .verify only.
# Usage: bash .verify/.setup/scripts/rp start
set -Eeuo pipefail

here="$(dirname "${BASH_SOURCE[0]}")"
# shellcheck source=rp-common.sh
source "${here}/rp-common.sh"
cd "${root}"

echo "## Private repository"
bash "${template}/verify.sh" || echo "(.verify was not pulled)"
# this script was read before the pull: run what follows from the new clone

echo
echo "## Detached runs (the newest of each)"
shopt -s nullglob
declare -A newest=()
# the names start with the date, so the last one of a kind is the newest
for f in "${work}"/tmp/????-??-??-{build,pub}-*.status; do
  name="${f##*/}"
  newest["${name:11}"]="${f}"
done
for kind in "${!newest[@]}"; do
  f="${newest[${kind}]}"
  printf '%s: %s\n' "${f##*/}" "$(tail -n 1 "${f}")"
done | sort
[[ ${#newest[@]} -gt 0 ]] || echo "none"

echo
echo "## Handoff"
cat .setup/ai/handoff.md 2> /dev/null || cat .setup/ai/plan.md

echo
echo "## To-do list"
cat .setup/todo/todo.txt 2> /dev/null || echo "none"
for f in .setup/todo/*; do
  [[ "${f##*/}" == "todo.txt" ]] || echo "attachment: ${f}"
done

echo
echo "## Specs"
bash "${here}/spec-status.sh" count

echo
echo "## Repositories"
bash "${here}/rp-status.sh" || echo "(no status)"
