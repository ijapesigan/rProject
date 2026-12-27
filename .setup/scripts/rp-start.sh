#!/usr/bin/env bash
# the variables come from rp-common.sh, which CI's ShellCheck does not follow
# shellcheck disable=SC1091,SC2154
# The "start" report of a session, in at most 60 lines: pull .verify, the
# pending pushes, the files that differ, the handoff ("Waiting for the user"
# and "Next"), the to-do list, the repositories, and the papers. In rProject,
# also the detached runs and the open specs. It changes .verify, and the pull
# copies the user's pushes into the project (verify.sh: the "O2G:" line).
# Usage, in a project folder: bash ../rProject/.verify/.setup/scripts/rp start
#   (in rProject: bash .verify/.setup/scripts/rp start)
#   RP_SCRATCH  the folder whose file count is checked (default /scratch/$USER)
set -Eeuo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=rp-common.sh
source "${here}/rp-common.sh"
cd "${project}"
name="$(basename "${project}")"
max_lines=60

# print stdin up to n lines, then how many are left and where they are
cap() {
  awk -v n="$1" -v path="$2" '
    NR <= n { line[NR] = $0 }
    END {
      if (NR <= n) { for (i = 1; i <= NR; i++) print line[i]; exit }
      for (i = 1; i < n; i++) print line[i]
      print "... " NR - n + 1 " more lines: " path
    }'
}

private_block() {
  local changed n
  echo "## ${name}: private repository"
  if [[ ${fallback} -eq 1 ]]; then
    echo "No project.R here or above: this is the report of rProject."
  fi
  if [[ "$(project_type)" == "review" ]]; then
    echo "a review: local only"
    return 0
  fi
  VERIFY_BASE=new bash "${template}/verify.sh" 2>&1 || echo "(.verify was not pulled)"
  grep -F '(pending)' .setup/logs/index.md 2> /dev/null |
    awk -F' *[|] *' '{ print "pending push: " $2 " " $4 }' | cap 5 .setup/logs/index.md
  changed="$(changed_files)"
  if [[ -n "${changed}" ]]; then
    n="$(wc -l <<< "${changed}")"
    echo "files that differ from .verify: ${n}"
    head -n 10 <<< "${changed}" | sed 's/^/  /'
  else
    echo "files that differ from .verify: 0"
  fi
  # one line when the mirror is behind; silent without one or without an answer
  RP_MIRROR_TIMEOUT=5 bash "${here}/rp-mirror.sh" --check 2> /dev/null |
    grep -F ': behind (' | sed 's/$/: rp mirror/' || true
}

runs_block() {
  local f kind run
  local -A newest=()
  echo "## Detached runs (the newest of each)"
  shopt -s nullglob
  # the names start with the date, so the last one of a kind is the newest
  for f in "${work}"/tmp/????-??-??-{build,pub}-*.status; do
    run="${f##*/}"
    newest["${run:11}"]="${f}"
  done
  shopt -u nullglob
  [[ ${#newest[@]} -gt 0 ]] || echo "none"
  for kind in "${!newest[@]}"; do
    f="${newest[${kind}]}"
    printf '%s: %s\n' "${f##*/}" "$(tail -n 1 "${f}")"
  done | sort -r | cap 6 "${work}/tmp/"
}

todo_block() {
  local f
  echo "## To-do list"
  if [[ -s .setup/todo/todo.txt ]]; then
    cap 8 "the same file" < .setup/todo/todo.txt
  else
    echo "none"
  fi
  for f in .setup/todo/*; do
    [[ ! -f "${f}" || "${f##*/}" == "todo.txt" ]] || echo "attachment: ${f}"
  done | cap 3 .setup/todo/
}

repositories_block() {
  [[ "$(project_type)" != "review" ]] || return 0
  echo "## Repositories"
  if [[ "${project}" == "${root}" ]]; then
    bash "${here}/rp-status.sh" 2>&1 || echo "(no status)"
  else
    bash "${here}/rp-status.sh" "${name}" 2>&1 || echo "(no status)"
  fi | cap 10 "rp status"
}

papers_block() {
  echo "## Papers"
  bash "${here}/rp-papers.sh" 2>&1 | cap 9 man-status/generated/dashboard.md
}

# The file limit of the scratch folder (Roar: 1,000,000 files; a job that hits
# it fails with "disk quota exceeded"). check_storage_quotas knows the user's
# quota; df knows only the file system's.
quota_block() {
  local folder="${RP_SCRATCH:-/scratch/${USER}}" used=""
  [[ -d "${folder}" ]] || return 0
  if command -v check_storage_quotas > /dev/null 2>&1; then
    used="$(check_storage_quotas 2> /dev/null |
      awk -v f="${folder}" '$1 == f { gsub(/[(%)]/, "", $NF); print $NF }' || true)"
  fi
  if [[ ! "${used}" =~ ^[0-9]+$ ]]; then
    used="$(df -Pi "${folder}" 2> /dev/null | awk 'NR == 2 { sub("%", "", $5); print $5 }')"
  fi
  if [[ "${used}" =~ ^[0-9]+$ && ${used} -gt 70 ]]; then
    echo "WARNING: ${folder} is at ${used}% of its file limit: rp tmp-clean"
  fi
}

# A manuscript or a talk pins its image by digest (rp sif-pin); an image built
# in the project (.sif/build.sh) needs no pin.
image_block() {
  local type
  type="$(project_type)"
  [[ "${type}" == "man" || "${type}" == "talk" ]] || return 0
  [[ ! -f .sif/build.sh ]] || return 0
  if ! grep -qsE 'docker://[A-Za-z0-9_./-]+@sha256:[0-9a-f]{64}' .sif/pull.sh; then
    echo "image: not pinned (.sif/pull.sh): show the digest, ask, then" \
      "rp sif-pin $(basename "${project}")"
  fi
}

handoff_text() {
  local text
  if [[ ! -f .setup/ai/handoff.md ]]; then
    if [[ -f .setup/ai/plan.md ]]; then
      cat .setup/ai/plan.md
    else
      echo "none"
    fi
    return 0
  fi
  text="$(awk '/^## / { keep = ($0 ~ /^## (Waiting for the user|Next)/) }
    keep && NF' .setup/ai/handoff.md)"
  # a handoff without these headings is shown from its top
  if [[ -n "${text}" ]]; then
    echo "${text}"
  else
    cat .setup/ai/handoff.md
  fi
}

# the pull comes first: the other blocks read what it brings
before="$(private_block)"
if [[ "${project}" == "${root}" ]]; then
  before+=$'\n'"$(runs_block)"
  release="$(sed -n 's/^- Next release: /next release: /p' .setup/ai/project.md 2> /dev/null || true)"
  [[ -z "${release}" ]] || before+=$'\n'"${release}"
  before+=$'\n'"$(bash "${here}/spec-status.sh" count 2>&1 || echo "(no spec count)")"
fi
after="$(
  todo_block
  repositories_block
  quota_block
  image_block
  papers_block
)"

# the handoff gets the lines that are left
path=".setup/ai/handoff.md"
[[ -f "${path}" ]] || path=".setup/ai/plan.md"
left=$((max_lines - $(wc -l <<< "${before}") - $(wc -l <<< "${after}") - 1))
echo "${before}"
echo "## Handoff (all of it: ${path})"
handoff_text | cap "${left}" "${path}"
echo "${after}"
