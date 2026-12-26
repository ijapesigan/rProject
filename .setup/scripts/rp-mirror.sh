#!/usr/bin/env bash
# rp-common.sh is sourced below: its variables are not assigned here
# shellcheck disable=SC1091,SC2154
# rp mirror: push the head of the project's private repository (GitHub, as
# fetched into .verify) to its mirror, the address in
# .setup/repo/private-mirror.md (a second private repository; none: no
# mirror). The mirror only receives: nothing is pulled from it. send.sh does
# the same after each send; this is for a push that failed, for the user's
# pushes from Overleaf, and for the first fill.
# Usage, in the project: bash ../rProject/.verify/.setup/scripts/rp mirror
#   --check  say whether the mirror is behind; push nothing
set -Eeuo pipefail

# shellcheck source=.setup/scripts/rp-common.sh
source "$(dirname "${BASH_SOURCE[0]}")/rp-common.sh"

check=0
if [[ "${1:-}" == "--check" ]]; then
  check=1
  shift
fi
if [[ $# -ne 0 ]]; then
  echo "usage: rp mirror [--check]" >&2
  exit 2
fi
name="$(basename "${project}")"
file="${project}/.setup/repo/private-mirror.md"
mirror=""
if [[ -f "${file}" ]]; then
  mirror="$(head -n 1 "${file}" | tr -d '[:space:]')"
fi
if [[ -z "${mirror}" || "${mirror}" == "none" ]]; then
  echo "mirror: ${name}: no mirror (.setup/repo/private-mirror.md)"
  exit 0
fi
if [[ ! -d "${project}/.verify/.git" ]]; then
  echo "mirror: ${name}: STOPPED: no .verify (bash .setup/scripts/verify.sh)" >&2
  exit 1
fi
git=(git -C "${project}/.verify")
branch="$("${git[@]}" symbolic-ref --short HEAD)"
"${git[@]}" fetch -q origin "${branch}"
head="$("${git[@]}" rev-parse "refs/remotes/origin/${branch}")"
if ! there="$("${git[@]}" ls-remote "${mirror}" "refs/heads/${branch}" \
  2> /dev/null)"; then
  # a mirror that does not exist yet is created by the first push (GitLab)
  there=""
fi
there="${there%%[[:space:]]*}"
if [[ "${there}" == "${head}" ]]; then
  echo "mirror: ${name}: up to date at ${head:0:7} (${mirror})"
  exit 0
fi
if [[ ${check} -eq 1 ]]; then
  echo "mirror: ${name}: behind (${there:0:7} there, ${head:0:7} on GitHub)"
  exit 0
fi
if ! "${git[@]}" push -q "${mirror}" \
  "refs/remotes/origin/${branch}:refs/heads/${branch}" > /dev/null 2>&1; then
  echo "mirror: ${name}: STOPPED: the push to ${mirror} failed" >&2
  exit 1
fi
echo "mirror: ${name}: pushed ${head:0:7} (${mirror})"
