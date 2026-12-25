#!/usr/bin/env bash

# "build rProject": build and publish rProject from the private repository.
# rProject only; run on the host (it needs SSH and gh):
#
#   bash .setup/scripts/build-rproject.sh [--rebuild] <image>
#
#   <image>     Apptainer image (agents pass ~/work/sif/docs.sif unless the user
#               names another)
#   --rebuild   publish a version equal to the public one (never a lower one)
#   BUILD=host  run make.sh here instead of as a Slurm job
#   DRY_RUN=1   make all only (make.sh's PUSH=0): no push
#   SBATCH_ARGS the job's options (default "--partition=basic")
#   SBATCH_ACCOUNT the job's account (slurm.sh has the default; the keyword
#               takes "on <account>")
#
# Agents start it detached, as build-docs.sh. The log is
# <work>/tmp/YYYY-MM-DD-build-rproject.log; the status file next to it says
# "running", then "done" or "STOPPED: <reason>". The keyword is the user's
# explicit request to push. The PUB checks and the record follow, as for "PUB".
# Output is quiet: the details go to the log (and make.sh to its own output);
# the script prints one line at the end ("done" or "STOPPED" and the log path).
# The download (a clone of the private repository) is throwaway: it is in
# <work>/tmp/YYYY-MM-DD-build-rproject/, where the Slurm job of make.sh finds
# it (in a Slurm job with BUILD=host: on the node's local disk), and a run that
# ends well removes it, leaving the log, the status file, and make.sh's output.
# A run that stops keeps it, with an OWNER file, and names it in its one line
# ("folder kept: <folder>"). It stops before the download when the scratch
# folder has fewer than 100,000 files free (rp-common.sh, free_files_check).
#
# It stops, before anything is built, when the newest private push is not
# verified or the version is not above the public one. Then the copy's
# .sim/make.sh publishes it (release-run.sh: 4 cores, 16 GB): this script has
# no git push of its own. R CMD check stops the build at any error, warning, or
# note (RCMDCHECK_ERROR_ON=note); with an image whose rProject is older than
# 0.0.123, which does not read that setting, make all runs once without a push
# first and its output is checked.

set -Eeuo pipefail

if [[ -z "${BUILD_RPROJECT_ROOT:-}" ]]; then
  BUILD_RPROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
  export BUILD_RPROJECT_ROOT
  build_copy="$(dirname "${BUILD_RPROJECT_ROOT}")/tmp/build-rproject-copy-$$.sh"
  mkdir -p "$(dirname "${build_copy}")"
  cp "${BASH_SOURCE[0]}" "${build_copy}"
  export BUILD_RPROJECT_COPY="${build_copy}"
  exec bash "${build_copy}" "$@"
fi

rebuild=FALSE
if [[ "${1:-}" == "--rebuild" ]]; then
  rebuild=TRUE
  shift
fi
if [[ $# -lt 1 ]]; then
  sed -n '6,15p' "$0" >&2
  exit 2
fi
image="$1"
dry_run="${DRY_RUN:-0}"
binds=(-B "${HOME}/work:$(readlink -f "${HOME}/work")")
if [[ -d /scratch/ibp5092 ]]; then
  binds+=(-B /scratch/ibp5092)
fi

root="${BUILD_RPROJECT_ROOT}"
# shellcheck source=.setup/scripts/slurm.sh disable=SC1091
source "${root}/.setup/scripts/slurm.sh"
work="$(dirname "${root}")"
dir="${work}/tmp/$(date +%Y-%m-%d)-build-rproject"
log_file="${dir}.log"
status_file="${dir}.status"
# the download: where the Slurm job of make.sh finds it; on the node's local
# disk when this is a Slurm job that runs make.sh itself
folder="${dir}"
if [[ -n "${SLURM_JOB_ID:-}" && "${BUILD:-}" == "host" ]]; then
  folder="${TMPDIR:-/tmp}/${USER}-${SLURM_JOB_ID}/build-rproject"
fi
gh="$(command -v gh || echo "${HOME}/.local/bin/gh")"
public_repo="$(tr -d '[:space:]' < "${root}/.setup/repo/public-github.md")"

for f in "${work}"/tmp/*-build-rproject.status; do
  [[ -f "${f}" ]] || continue
  read -r state pid host _ < "${f}" || true
  [[ "${state:-}" == running ]] || continue
  if [[ "${host}" != "$(hostname)" ]] || kill -0 "${pid}" 2>/dev/null; then
    echo "build-rproject.sh: another run is running (${f}: $(cat "${f}"))" >&2
    exit 1
  fi
done

mkdir -p "${folder}"
# quiet: everything goes to the log; the caller sees one summary line (fd 3)
exec 3>&1
exec >> "${log_file}" 2>&1

log() { echo "[$(date '+%F %T')] $*"; }
reason=""
final=""
fail() {
  reason="$*"
  log "STOPPED: $*"
  exit 1
}
# remove the download: only the folder that this run made (its name is
# checked, and a link is left alone)
remove_folder() {
  case "${folder}" in
    "${work}/tmp/"*-build-rproject) ;;
    "${TMPDIR:-/tmp}/${USER}-"*/build-rproject) ;;
    *) return 0 ;;
  esac
  [[ -d "${folder}" && ! -L "${folder}" ]] || return 0
  cd "${work}" || return 0
  rm -rf "${folder:?}"
}
finish() {
  local code=$? kept="" keep_until
  # not from inside a folder that may go
  cd "${work}" 2> /dev/null || true
  if [[ ${code} -eq 0 ]]; then
    # a good run leaves its log, its status, and the output of make.sh
    remove_folder || true
    [[ -s "${dir}.check.txt" ]] || rm -f "${dir}.check.txt"
    echo "done $(date '+%F %T')" > "${status_file}"
    echo "build-rproject: done; ${final:-finished}; log: ${log_file}" >&3
  else
    # a stopped run keeps its download and names it; an empty folder goes
    if [[ -d "${folder}" ]] && ! rmdir "${folder}" 2> /dev/null; then
      keep_until="$(date -d '+7 days' +%F 2> /dev/null || date +%F)"
      printf 'project: rProject\nwhy: build-rproject.sh stopped\nuntil: %s\n' \
        "${keep_until}" > "${folder}/OWNER" || true
      kept="; folder kept: ${folder}"
      log "folder kept: ${folder}"
    fi
    echo "STOPPED $(date '+%F %T'): ${reason:-exit ${code}}${kept}" > "${status_file}"
    echo "build-rproject: STOPPED: ${reason:-exit ${code}}${kept}; log: ${log_file}" >&3
  fi
  rm -f "${BUILD_RPROJECT_COPY:-}"
}
trap finish EXIT
trap 'reason="hangup"; exit 129' HUP
trap 'reason="interrupted"; exit 130' INT
trap 'reason="terminated"; exit 143' TERM
echo "running $$ $(hostname) $(date '+%F %T')" > "${status_file}"

[[ -f "${image}" ]] || fail "no image ${image}"
[[ -x "${gh}" ]] || fail "gh not found"
# scratch limits the number of files: stop before the download when few are free
# shellcheck source=.setup/scripts/rp-common.sh disable=SC1091
free="$(source "${root}/.setup/scripts/rp-common.sh" && free_files_check)" ||
  fail "${free:-free_files_check (rp-common.sh) failed}"

ssh_host() {
  local owner=$1
  if grep -q "Hi ${owner}!" <<< "$(ssh -o BatchMode=yes -T git@github.com 2>&1)"; then
    echo "github.com"
  else
    echo "github-${owner}"
  fi
}
private_host="$(ssh_host jeksterslab-psu)"
public_host="$(ssh_host ijapesigan)"
if [[ "${public_host}" != "github.com" ]]; then
  export GIT_CONFIG_COUNT=1
  export GIT_CONFIG_KEY_0="url.git@${public_host}:.insteadOf"
  export GIT_CONFIG_VALUE_0="git@github.com:"
fi

# the private repository, into a copy
copy="${folder}/rProject"
rm -rf "${copy:?}"
git clone -q "git@${private_host}:jeksterslab-psu/rProject.git" "${copy}" ||
  fail "cannot download jeksterslab-psu/rProject"
cd "${copy}"
head_sha="$(git rev-parse --short=7 HEAD)"
log "private ${head_sha}"

# nothing unverified gets published: the newest row for a private commit, or
# the record pushed right after it, is verified
index=".setup/logs/index.md"
# as bytes, to keep this file ASCII: U+2713 in the index, U+2716 in R CMD check
check_mark=$'\xe2\x9c\x93'
cross_mark=$'\xe2\x9c\x96'
verified="$(grep -E '^\| [0-9-]+ \| [0-9a-f]{7,} \|' "${index}" | head -n 1 || true)"
[[ -n "${verified}" ]] || fail "no private push in ${index}"
[[ "${verified}" == *"${check_mark}"* ]] || fail "the newest push in ${index} is not verified: ${verified}"
recorded="$(printf '%s' "${verified}" | cut -d'|' -f3 | tr -d '[:space:]')"
git merge-base --is-ancestor "${recorded}" HEAD ||
  fail "the verified ${recorded} is not in the private history"
later="$(git diff --name-only "${recorded}" HEAD | grep -v -E '^\.setup/(logs|ai|notes)/' || true)"
[[ -z "${later}" ]] || fail "files changed after the verified ${recorded}: ${later}"

# the version rule
version="$(sed -n 's/^Version: *//p' DESCRIPTION)"
public_version="$("${gh}" api "repos/${public_repo}/contents/DESCRIPTION" --jq .content |
  base64 -d | sed -n 's/^Version: *//p')"
newest="$(printf '%s\n%s\n' "${version}" "${public_version}" | sort -V | tail -n 1)"
if [[ "${version}" == "${public_version}" ]]; then
  [[ "${rebuild}" == TRUE ]] || fail "${version} is already public: use --rebuild"
elif [[ "${newest}" != "${version}" ]]; then
  fail "private ${version} is below public ${public_version}"
fi
log "private ${version}, public ${public_version}"

# make.sh on the copy: make project, then make release (make all, the secret
# scan, make auto). The one push is make auto's; DRY_RUN=1 is PUSH=0 (make all)
out="${dir}.make.out"
log "make.sh (output: ${out}; account: ${SBATCH_ACCOUNT})"
push=1
[[ "${dry_run}" == "1" ]] && push=0
# strict: R CMD check stops the build on a note (Build(), rProject 0.0.123).
# An image with an older rProject does not: there, make all runs once without
# a push first, and its output is read before anything is published.
run_make() {
  PUSH=$1 CPUS=4 MEM=16G RCMDCHECK_ERROR_ON=note NOT_CRAN=true \
    SBATCH_ARGS="${SBATCH_ARGS:---partition=basic}" \
    JOB_NAME=build-rproject RELEASE_RUN_ROOT="${root}" \
    bash "${root}/.setup/scripts/release-run.sh" "${copy}" "${image}" "$2"
}
not_clean() {
  grep -E '^Status: .*(ERROR|WARNING|NOTE)|[1-9][0-9]* (error|warning|note)s? '"${cross_mark}" "$1" > "${dir}.check.txt"
}
in_image="$(cd / && apptainer exec "${binds[@]}" "${image}" Rscript --vanilla -e \
  'cat(as.character(packageVersion("rProject")))' 2> /dev/null || echo 0)"
oldest="$(printf '%s\n%s\n' "${in_image}" 0.0.123 | sort -V | head -n 1)"
if [[ "${oldest}" != "0.0.123" && "${push}" == "1" ]]; then
  log "the image has rProject ${in_image}: make all first, without a push"
  result="$(run_make 0 "${dir}.make-all.out")" ||
    fail "make all: ${result} (see ${dir}.make-all.out)"
  if not_clean "${dir}.make-all.out"; then
    fail "R CMD check is not clean: $(head -n 3 "${dir}.check.txt" | tr '\n' ' ')"
  fi
  log "make all done; R CMD check is clean"
fi
result="$(run_make "${push}" "${out}")" ||
  fail "make.sh: ${result} (see ${out})"
log "make.sh: ${result}"
notes=""
if not_clean "${out}"; then
  notes="; R CMD check is NOT clean: $(head -n 3 "${dir}.check.txt" | tr '\n' ' ')"
  log "R CMD check is not clean (${dir}.check.txt)"
fi
case "${result}" in
  built)
    final="dry run, nothing pushed${notes}"
    ;;
  skipped)
    fail "nothing to commit${notes}"
    ;;
  pushed*)
    read -r _ sha tag <<< "${result}"
    log "pushed ${sha:0:8}, tag ${tag}"
    final="${version} pushed as ${sha:0:8}, tag ${tag}${notes}"
    ;;
esac
[[ -z "${notes}" ]] || fail "${final}"
remove_folder
log "done; download removed; the PUB checks and the record follow. Log: ${log_file}"
