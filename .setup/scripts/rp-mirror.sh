#!/usr/bin/env bash
# rp-common.sh is sourced below: its variables are not assigned here
# shellcheck disable=SC1091,SC2154
# rp mirror: push the head of the project's private repository (GitHub) to its
# mirror, the address in .setup/repo/private-mirror.md (a second private
# repository; none: no mirror). The mirror only receives: nothing is pulled
# from it. send.sh does the same after each send; this is for a push that
# failed, for the user's pushes from Overleaf, and for the first fill.
# Usage, in the project: bash ../rProject/.verify/.setup/scripts/rp mirror
#   all      every folder next to rProject with a .verify clone and an
#            address, at most 4 at a time: one line per project that was
#            behind or failed, then a summary line
#   --check  say whether the mirror is behind; push nothing, fetch nothing
#   RP_MIRROR_TIMEOUT  seconds for a call that reads a remote (default 60); a
#                      fetch or a push gets ten times that
set -Eeuo pipefail

# shellcheck source=.setup/scripts/rp-common.sh
source "$(dirname "${BASH_SOURCE[0]}")/rp-common.sh"

all=0
check=0
for arg in "$@"; do
  case "${arg}" in
    all) all=1 ;;
    --check) check=1 ;;
    *)
      echo "usage: rp mirror [all] [--check]" >&2
      exit 2
      ;;
  esac
done
seconds="${RP_MIRROR_TIMEOUT:-60}"
if [[ ! "${seconds}" =~ ^[1-9][0-9]*$ ]]; then
  echo "rp mirror: RP_MIRROR_TIMEOUT is not a number: ${seconds}" >&2
  exit 2
fi
jobs_max=4

# the address of a project folder's mirror; empty: no mirror
address() {
  local file="$1/.setup/repo/private-mirror.md" value=""
  if [[ -f "${file}" ]]; then
    value="$(head -n 1 "${file}" | tr -d '[:space:]')"
  fi
  [[ "${value}" == "none" ]] || echo "${value}"
}

# <clone> <remote> <branch>: the remote's commit; empty when it has no such
# branch; fails when the remote does not answer
remote_head() {
  local line
  line="$(timeout -k 5 "${seconds}" git -C "$1" ls-remote "$2" \
    "refs/heads/$3" 2> /dev/null < /dev/null)" || return 1
  echo "${line%%[[:space:]]*}"
}

# <project folder> <address>: one line; it runs in an `if`, where set -e is
# off, so every command that may fail is handled
mirror_one() {
  local name clone="$1/.verify" mirror="$2" branch head there
  local long=$((seconds * 10))
  name="$(basename "$1")"
  if ! branch="$(git -C "${clone}" symbolic-ref --short HEAD 2> /dev/null)"; then
    echo "mirror: ${name}: STOPPED: .verify is not on a branch"
    return 1
  fi
  if ! head="$(remote_head "${clone}" origin "${branch}")" ||
    [[ -z "${head}" ]]; then
    echo "mirror: ${name}: STOPPED: no answer from GitHub (${branch})"
    return 1
  fi
  if there="$(remote_head "${clone}" "${mirror}" "${branch}")"; then
    if [[ "${there}" == "${head}" ]]; then
      echo "mirror: ${name}: up to date at ${head:0:7} (${mirror})"
      return 0
    fi
    if [[ ${check} -eq 1 ]]; then
      echo "mirror: ${name}: behind (${there:0:7} there, ${head:0:7} on GitHub)"
      return 0
    fi
  elif [[ ${check} -eq 1 ]]; then
    echo "mirror: ${name}: STOPPED: no answer from ${mirror}, or not created yet"
    return 1
  fi
  # a mirror that does not exist yet is created by the first push (GitLab)
  if ! timeout -k 5 "${long}" git -C "${clone}" fetch -q origin "${branch}" \
    > /dev/null 2>&1 < /dev/null ||
    ! head="$(git -C "${clone}" rev-parse "refs/remotes/origin/${branch}")"; then
    echo "mirror: ${name}: STOPPED: the fetch from GitHub failed"
    return 1
  fi
  if ! timeout -k 5 "${long}" git -C "${clone}" push -q "${mirror}" \
    "${head}:refs/heads/${branch}" > /dev/null 2>&1 < /dev/null; then
    echo "mirror: ${name}: STOPPED: the push to ${mirror} failed"
    return 1
  fi
  echo "mirror: ${name}: pushed ${head:0:7} (${mirror})"
}

if [[ ${all} -eq 0 ]]; then
  name="$(basename "${project}")"
  mirror="$(address "${project}")"
  if [[ -z "${mirror}" ]]; then
    echo "mirror: ${name}: no mirror (.setup/repo/private-mirror.md)"
    exit 0
  fi
  if [[ ! -d "${project}/.verify/.git" ]]; then
    echo "mirror: ${name}: STOPPED: no .verify (bash .setup/scripts/verify.sh)" >&2
    exit 1
  fi
  if ! line="$(mirror_one "${project}" "${mirror}")"; then
    echo "${line}" >&2
    exit 1
  fi
  echo "${line}"
  exit 0
fi

# all: each project writes its line to its own file
lines="$(mktemp -d)"
trap 'rm -rf "${lines:?}"' EXIT
n=0
without=0
for dir in "${work}"/*/; do
  dir="${dir%/}"
  [[ -d "${dir}/.verify/.git" ]] || continue
  mirror="$(address "${dir}")"
  if [[ -z "${mirror}" ]]; then
    without=$((without + 1))
    continue
  fi
  while [[ "$(jobs -pr | wc -l)" -ge ${jobs_max} ]]; do
    # a failed project is in its line
    wait -n || true
  done
  n=$((n + 1))
  # a failure is in the line (STOPPED), not in the status
  { mirror_one "${dir}" "${mirror}" || true; } \
    > "${lines}/$(basename "${dir}")" &
done
wait
count() {
  cat "${lines}"/* 2> /dev/null | grep -cE "^mirror: [^ ]+: $1" || true
}
cat "${lines}"/* 2> /dev/null | grep -vE '^mirror: [^ ]+: up to date' || true
failed="$(count STOPPED)"
if [[ ${check} -eq 1 ]]; then
  moved="$(count behind) behind"
else
  moved="$(count pushed) pushed"
fi
echo "mirror all: ${n} projects: $(count 'up to date') up to date, ${moved}," \
  "${failed} failed; ${without} without an address"
[[ ${failed} -eq 0 ]]
