#!/usr/bin/env bash

# Publish the docker projects in order ("build docs"), each with its own
# .sim/make.sh, then build docs.sif and docs-plus.sif (local files: nothing
# public). rProject only; run on the host (it needs SSH and gh):
#
#   bash .setup/scripts/build-docs.sh [--only <project>] [--no-images] <image> [first]
#   bash .setup/scripts/build-docs.sh --images-only <image>
#
#   <image>    Apptainer image for make.sh (e.g., ~/work/sif/docs.sif)
#   [first]    resume the list from this project
#   --only     run one project ("build docs only": --only docker-docs)
#   --no-images  do not build docs.sif and docs-plus.sif after docker-docs
#   --images-only  build docs.sif and docs-plus.sif only ("build sif"): no push
#   DRY_RUN=1  make all only (make.sh's PUSH=0): no push, no images
#
# Agents start it detached, so it survives an SSH disconnect or the end of
# the session:
#   setsid nohup bash .setup/scripts/build-docs.sh ... > /dev/null 2>&1 < /dev/null &
# The log is <work>/tmp/YYYY-MM-DD-build-docs.log; the status file next to it
# (.status) says "running <pid> <host> <start>", then "done <time>" or
# "STOPPED <time>: <reason>". The script refuses to start while another run
# is running.
# Output is quiet: the details go to the log; the script prints one line at
# the end ("done" or "STOPPED", the counts, and the log path). Read the log
# with grep or tail.
#
# The projects and their order: .setup/scripts/build-docs.txt.
# Per project: the private repository is downloaded (Template() first when
# the Makefile or make-project.R is missing), and its .sim/make.sh publishes it
# (release-run.sh: make project, then make release; a Slurm job where sbatch
# exists; SBATCH_ARGS has more options). This script has no git push
# of its own, and Public() stops a push that would delete a workflow. The
# image itself is built and published by the public repository's CI, which the
# push starts. The script waits
# for Make Project on the pushed commit, then for "Docker Build and Push
# [multi]" (it runs on the commit that Make Project pushes), retries failed
# multi jobs once (as the login of the repository's owner, gh-as.sh; every
# other gh call uses the active login), and stops at the first failure.
# After docker-docs: docs-plus/run-def.sh builds both images on one core into
# a staging folder in <work>/tmp (temporary build files: the node's local disk
# in a Slurm job, else <work>/tmp/apptainer; BUILD_BASE overrides); an image replaces the current one only if that one is not
# in use (open on this node, or a Slurm job of the user whose script uses it:
# comments do not count, and a project's .sim/make.sh uses the image that its
# .sif/pull.sh or .sif/build.sh names). Where sbatch exists,
# the images build as a Slurm job (1 core, 16 GB, 12 h), which
# this script waits for; BUILD=host builds them here instead. The images need
# docker-docs only, so the job starts right after it, and the projects listed
# after docker-docs (docker-rocker) are published while it runs; the script
# waits for the job at the end, and before it stops on a later project.
#
# The script runs from a copy of itself in <work>/tmp, so an edit to this file
# cannot reach a running build (bash reads a running script from disk).
#
# The downloads are throwaway: a run that ends well removes them and leaves
# its logs and status files; a run that stops keeps them, with an OWNER file,
# and names the folder in its one line and in the status file ("folder kept:
# <folder>"). It stops before the downloads when the scratch folder has fewer
# than 100,000 files free (rp-common.sh, free_files_check).

set -Eeuo pipefail

if [[ -z "${BUILD_DOCS_ROOT:-}" ]]; then
  BUILD_DOCS_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
  export BUILD_DOCS_ROOT
  build_docs_copy="$(dirname "${BUILD_DOCS_ROOT}")/tmp/build-docs-copy-$$.sh"
  mkdir -p "$(dirname "${build_docs_copy}")"
  cp "${BASH_SOURCE[0]}" "${build_docs_copy}"
  export BUILD_DOCS_COPY="${build_docs_copy}"
  exec bash "${build_docs_copy}" "$@"
fi

images=TRUE
images_only=FALSE
only=""
while [[ $# -gt 0 ]]; do
  case "$1" in
    --only)
      only="$2"
      shift 2
      ;;
    --no-images)
      images=FALSE
      shift
      ;;
    --images-only)
      images_only=TRUE
      shift
      ;;
    *) break ;;
  esac
done
if [[ $# -lt 1 ]]; then
  sed -n '6,15p' "$0" >&2
  exit 2
fi
image="$1"
first="${2:-}"
# always bind ~/work (a symlink or a folder) and, on Roar, /scratch/ibp5092
binds=(-B "${HOME}/work:$(readlink -f "${HOME}/work")")
if [[ -d /scratch/ibp5092 ]]; then
  binds+=(-B /scratch/ibp5092)
fi
dry_run="${DRY_RUN:-0}"

root="${BUILD_DOCS_ROOT}"
# the account of every job (SBATCH_ACCOUNT), and slurm_wait; slurm.sh sets
# these two, named here for a shellcheck that does not follow sources
slurm_job=""
slurm_state=""
# shellcheck source=.setup/scripts/slurm.sh disable=SC1091
source "${root}/.setup/scripts/slurm.sh"
# gh_as: one gh command as the login of a public repository's owner
# shellcheck source=.setup/scripts/gh-as.sh disable=SC1091
source "${root}/.setup/scripts/gh-as.sh"
list="${root}/.setup/scripts/build-docs.txt"
work="$(dirname "${root}")"
# the Slurm job of the image step shares the run's folder and log
dir="${BUILD_DOCS_DIR:-${work}/tmp/$(date +%Y-%m-%d)-build-docs}"
log_file="${dir}.log"
gh="$(command -v gh || echo "${HOME}/.local/bin/gh")"
sif_dir="/storage/home/${USER}/work/sif"

status_file="${dir}.status"
if [[ -n "${BUILD_DOCS_CHILD:-}" ]]; then
  status_file="${dir}.images-status"
fi

# one run at a time: a status file of any date that says "running", with
# its process alive (or on another host, where it cannot be checked)
for f in "${work}"/tmp/*-build-docs.status; do
  [[ -z "${BUILD_DOCS_CHILD:-}" ]] || break
  [[ -f "${f}" ]] || continue
  read -r state pid host _ < "${f}" || true
  [[ "${state:-}" == running ]] || continue
  if [[ "${host}" != "$(hostname)" ]] || kill -0 "${pid}" 2>/dev/null; then
    echo "build-docs.sh: another run is running (${f}: $(cat "${f}"))" >&2
    exit 1
  fi
done

mkdir -p "${dir}"
# quiet: everything goes to the log; the caller sees one summary line (fd 3)
exec 3>&1
exec >> "${log_file}" 2>&1

log() { echo "[$(date '+%F %T')] $*"; }
reason=""
summary=()
built=""
images_pid=""
# failed: the command that ended the run without fail (the ERR trap)
failed=""
# images_last: before a stop, the result of the images job that was started
# after docker-docs
images_last() {
  [[ -n "${images_pid}" ]] || return 0
  log "stopping (${reason}); waiting for the images job first"
  if images_wait; then
    log "images: Slurm job ${slurm_job} ${slurm_state}"
  else
    log "images: Slurm job ${slurm_job:--} ${slurm_state} (see ${dir}.images-*.out)"
  fi
}
fail() {
  reason="$*"
  images_last
  log "STOPPED: $*"
  log "downloads kept in ${dir}"
  exit 1
}
finish() {
  local code=$? kept="" keep_until
  # a command that failed without fail: name it, and wait for the images job
  # (not after a signal, which sets the reason)
  if [[ ${code} -ne 0 && -z "${reason}" ]]; then
    reason="exit ${code}${failed:+ at ${failed}}"
    images_last
    log "STOPPED: ${reason}"
  fi
  # not from inside a folder that may go
  cd "${work}" 2> /dev/null || true
  local ok=0 skipped=0 line
  for line in "${summary[@]:-}"; do
    [[ "${line}" == *"| ok |" ]] && ok=$((ok + 1))
    [[ "${line}" == *"| skipped |" ]] && skipped=$((skipped + 1))
  done
  if [[ ${code} -eq 0 ]]; then
    echo "done $(date '+%F %T')" > "${status_file}"
    [[ -n "${BUILD_DOCS_CHILD:-}" ]] ||
      echo "build-docs: done; ${ok} published, ${skipped} skipped;${built:+${built};} log: ${log_file}" >&3
  else
    # a stopped run keeps its downloads and names the folder; an empty folder
    # goes (the Slurm job of the image step shares the folder: it leaves it)
    if [[ -z "${BUILD_DOCS_CHILD:-}" && -d "${dir}" ]] &&
      ! rmdir "${dir}" 2> /dev/null; then
      keep_until="$(date -d '+7 days' +%F 2> /dev/null || date +%F)"
      printf 'project: rProject\nwhy: build-docs.sh stopped\nuntil: %s\n' \
        "${keep_until}" > "${dir}/OWNER" || true
      kept="; folder kept: ${dir}"
    fi
    echo "STOPPED $(date '+%F %T'): ${reason:-exit ${code}}${kept}" > "${status_file}"
    [[ -n "${BUILD_DOCS_CHILD:-}" ]] ||
      echo "build-docs: STOPPED: ${reason:-exit ${code}}${kept}; ${ok} published; log: ${log_file}" >&3
  fi
  if [[ -z "${BUILD_DOCS_CHILD:-}" && -n "${BUILD_DOCS_COPY:-}" ]]; then
    rm -f "${BUILD_DOCS_COPY}"
  fi
}
trap finish EXIT
trap 'failed="line ${LINENO}: ${BASH_COMMAND}"' ERR
trap 'reason="hangup"; exit 129' HUP
trap 'reason="interrupted"; exit 130' INT
trap 'reason="terminated"; exit 143' TERM
echo "running $$ $(hostname) $(date '+%F %T')" > "${status_file}"

[[ -f "${image}" ]] || fail "no image ${image}"
[[ -x "${gh}" ]] || fail "gh not found"
# scratch limits the number of files: stop before the downloads and the
# images when few are free
# shellcheck source=.setup/scripts/rp-common.sh disable=SC1091
free="$(source "${root}/.setup/scripts/rp-common.sh" && free_files_check)" ||
  fail "${free:-free_files_check (rp-common.sh) failed}"

# script_uses <job script> <image file>: does the Slurm job script use the
# image? A comment does not count: the header of every .sim/make.sh names
# docs.sif. A project's .sim/make.sh takes docs.sif only when the project has
# no image of its own: with .sif/pull.sh (a pin) or .sif/build.sh, it uses the
# file that script names. (2026-12-24: the job of a manuscript, on its pinned
# image, kept a new docs.sif staged.)
script_uses() {
  local script=$1 name=$2 project own
  local pattern="(^|[^A-Za-z0-9_.-])${name//./[.]}([^A-Za-z0-9_.-]|\$)"
  [[ -f "${script}" ]] || return 1
  # counted, not grep -q: with pipefail, an early exit fails the first grep
  [[ "$(grep -v '^[[:space:]]*#' "${script}" | grep -cE "${pattern}" || true)" -gt 0 ]] ||
    return 1
  if [[ "$(basename "${script}")" == make.sh ]]; then
    project="$(dirname "$(dirname "${script}")")"
    for own in "${project}/.sif/pull.sh" "${project}/.sif/build.sh"; do
      [[ -f "${own}" ]] || continue
      [[ "$(grep -v '^[[:space:]]*#' "${own}" | grep -cE "${pattern}" || true)" -gt 0 ]] ||
        return 1
    done
  fi
  return 0
}

# images_as_job: do the images build as a Slurm job of their own?
images_as_job() {
  [[ "${images}" == TRUE && "${dry_run}" != "1" && "${BUILD:-}" != "host" ]] &&
    [[ -z "${SLURM_JOB_ID:-}" ]] && command -v sbatch > /dev/null 2>&1
}
# images_submit: the image step as a Slurm job (this script, --images-only);
# it waits for the job, and sets slurm_job and slurm_state
images_submit() {
  BUILD_DOCS_CHILD=1 BUILD_DOCS_DIR="${dir}" slurm_wait --cpus-per-task=1 \
    --mem=16G --time=12:00:00 --job-name=build-docs-images \
    --output="${dir}.images-%j.out" --export=ALL \
    --wrap="bash ${BUILD_DOCS_COPY} --images-only ${image}"
}
# images_start: images_submit in the background, so the next project runs
# meanwhile; its result ("<code> <job> <state>") goes to a file
images_start() {
  rm -f "${dir}.images-result"
  (
    trap - EXIT HUP INT TERM
    code=0
    images_submit || code=$?
    echo "${code} ${slurm_job:--} ${slurm_state}" > "${dir}.images-result"
  ) &
  images_pid=$!
}
# images_wait: wait for images_start; sets slurm_job and slurm_state, and
# returns 0 only when the job is COMPLETED
images_wait() {
  local pid="${images_pid}" code=1 job="" state="no result"
  images_pid=""
  [[ -n "${pid}" ]] || return 0
  wait "${pid}" || true
  if [[ -f "${dir}.images-result" ]]; then
    read -r code job state < "${dir}.images-result" || true
    rm -f "${dir}.images-result"
  fi
  slurm_job="${job}"
  slurm_state="${state}"
  [[ "${code}" == "0" ]]
}

# projects to run
mapfile -t projects < <(grep -v -e '^#' -e '^[[:space:]]*$' "${list}")
if [[ "${images_only}" == TRUE ]]; then
  [[ -z "${only}" && -z "${first}" && "${images}" == TRUE ]] ||
    fail "--images-only takes no project, [first], or --no-images"
  projects=()
elif [[ -n "${only}" ]]; then
  grep -qx "${only}" < <(printf '%s\n' "${projects[@]}") || fail "${only} is not in ${list}"
  projects=("${only}")
elif [[ -n "${first}" ]]; then
  start=-1
  for i in "${!projects[@]}"; do
    [[ "${projects[$i]}" == "${first}" ]] && start=$i
  done
  [[ ${start} -ge 0 ]] || fail "${first} is not in ${list}"
  projects=("${projects[@]:${start}}")
fi
log "projects: ${projects[*]:-(none: images only)}"
log "downloads: ${dir}"
log "account: ${SBATCH_ACCOUNT}"

# GitHub over SSH: github.com, else the <owner> alias in ~/.ssh/config
# (Roar has no default key). url.insteadOf is set for this script only.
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
log "SSH: private via ${private_host}, public via ${public_host}"

# the public rProject must have the version in DESCRIPTION: the docs image
# installs rProject from the public repository
version="$(sed -n 's/^Version: *//p' "${root}/DESCRIPTION")"
public_version="$("${gh}" api repos/ijapesigan/rProject/contents/DESCRIPTION \
  --jq .content | base64 -d | sed -n 's/^Version: *//p')"
[[ "${public_version}" == "${version}" ]] ||
  fail "public rProject is ${public_version}, DESCRIPTION is ${version}: PUB first"
log "public rProject ${public_version}"

# report only: the RStudio pins against rocker-versioned2 (never stops the run)
bash "${root}/.setup/scripts/rocker-pins.sh" --remote ||
  log "rocker pins: differ or not checked (report only; see above)"

# run_wait <repo> <workflow> <jq select>: wait (up to <minutes>) for the
# newest matching run to complete; prints "<conclusion> <id> <sha>"
run_wait() {
  local repo=$1 workflow=$2 select=$3 minutes=$4 i out
  for ((i = 0; i < minutes * 2; i++)); do
    out="$("${gh}" run list -R "${repo}" --workflow "${workflow}" --limit 20 \
      --json createdAt,headSha,status,conclusion,databaseId \
      --jq "[.[] | select(${select})] | sort_by(.createdAt) | last |
        select(. != null) | \"\(.status) \(.conclusion) \(.databaseId) \(.headSha[0:8])\"" \
      2>/dev/null || true)"
    if [[ "${out}" == completed* ]]; then
      echo "${out#completed }"
      return 0
    fi
    sleep 30
  done
  echo "timeout"
  return 1
}

# id_wait <repo> <run id> <minutes>: wait for a rerun; prints its conclusion
id_wait() {
  local repo=$1 id=$2 minutes=$3 i out
  for ((i = 0; i < minutes * 2; i++)); do
    out="$("${gh}" run view "${id}" -R "${repo}" --json status,conclusion \
      --jq '"\(.status) \(.conclusion)"' 2>/dev/null || true)"
    if [[ "${out}" == completed* ]]; then
      echo "${out#completed }"
      return 0
    fi
    sleep 30
  done
  echo "timeout"
  return 1
}

# rerun_failed <repo> <run id>: rerun the failed jobs of a run, as the login of
# the repository's owner; when it is refused (no such login, or a token
# without the permission), prints why and what to click
rerun_failed() {
  local repo=$1 id=$2 out
  if ! out="$(gh_as "${repo%%/*}" run rerun "${id}" -R "${repo}" --failed 2>&1)"; then
    echo "the rerun was refused ($(head -n 1 <<< "${out}")); click \"Re-run failed jobs\":" \
      "https://github.com/${repo}/actions/runs/${id}"
    return 1
  fi
}

previous=""
for p in "${projects[@]}"; do
  # the images need docker-docs only: their job runs during the next projects
  if [[ "${previous}" == docker-docs && -z "${images_pid}" ]] && images_as_job; then
    log "images: Slurm job (account ${SBATCH_ACCOUNT}, 1 core, 16 GB, 12 h); ${p} runs meanwhile"
    images_start
  fi
  previous="${p}"
  log "== ${p}"
  rm -rf "${dir:?}/${p}"
  git clone -q "git@${private_host}:jeksterslab-psu/${p}.git" "${dir}/${p}" ||
    fail "cannot download jeksterslab-psu/${p}"
  cd "${dir}/${p}"
  repo="$(tr -d '[:space:]' < .setup/repo/public-github.md)"
  # a copy without the Makefile or make-project.R (tier 2): write the
  # template files first, with the image's rProject
  if [[ ! -f Makefile || ! -f .setup/scripts/make-project.R ]]; then
    apptainer exec "${binds[@]}" "${image}" Rscript -e "rProject::Template(\"${PWD}\")" ||
      fail "${p}: Template()"
  fi
  # the project's .sim/make.sh: make project, then make release (make all, the
  # secret scan, make auto); the one push is make auto's. DRY_RUN=1: make all
  push=1
  [[ "${dry_run}" == "1" ]] && push=0
  since="$(date -u '+%Y-%m-%dT%H:%M:%SZ')"
  cd "${dir}"
  result="$(PUSH=${push} JOB_NAME="${p}" SBATCH_ARGS="${SBATCH_ARGS:-}" \
    RELEASE_RUN_ROOT="${root}" bash "${root}/.setup/scripts/release-run.sh" \
    "${dir}/${p}" "${image}" "${dir}.${p}.out")" ||
    fail "${p}: make.sh ${result} (see ${dir}.${p}.out)"
  log "${p}: make.sh ${result}"
  case "${result}" in
    skipped)
      summary+=("| ${p} | (nothing to commit) | | | skipped |")
      continue
      ;;
    built)
      summary+=("| ${p} | (dry run) | | | |")
      continue
      ;;
  esac
  read -r _ sha _ <<< "${result}"
  log "${p}: pushed ${sha:0:8} to ${repo}"
  make_project="$(run_wait "${repo}" "Make Project" ".headSha == \"${sha}\"" 240)" ||
    fail "${p}: Make Project ${make_project}"
  log "${p}: Make Project ${make_project}"
  [[ "${make_project}" == success* ]] || fail "${p}: Make Project ${make_project}"
  multi="$(run_wait "${repo}" "Docker Build and Push [multi]" \
    ".createdAt >= \"${since}\"" 360)" || fail "${p}: multi ${multi}"
  if [[ "${multi}" != success* ]]; then
    id="$(echo "${multi}" | cut -d ' ' -f 2)"
    log "${p}: multi ${multi}; rerunning the failed jobs once"
    result="$(rerun_failed "${repo}" "${id}")" || fail "${p}: multi ${multi}; ${result}"
    sleep 60
    result="$(id_wait "${repo}" "${id}" 360)" || fail "${p}: multi rerun ${result}"
    multi="${result} ${id} (rerun)"
    [[ "${result}" == success* ]] || fail "${p}: multi rerun ${result}"
  fi
  log "${p}: Docker Build and Push [multi] ${multi}"
  summary+=("| ${p} | ${sha:0:8} | ${make_project} | ${multi} | ok |")
done

# docs.sif and docs-plus.sif, after docker-docs (or alone, --images-only:
# the download only brings run-def.sh and docs-plus.def; nothing is pushed)
# the image step as a Slurm job: the job is this script, --images-only
if [[ -n "${images_pid}" ]]; then
  # started after docker-docs
  log "images: waiting for the Slurm job"
  images_wait ||
    fail "images: Slurm job ${slurm_job:--} ${slurm_state} (see ${dir}.images-*.out)"
  log "images: Slurm job ${slurm_job} ${slurm_state}"
  images=FALSE
  images_only_done=TRUE
elif images_as_job &&
  { [[ "${images_only}" == TRUE ]] ||
    grep -qx docker-docs < <(printf '%s\n' "${projects[@]}"); }; then
  log "images: Slurm job (account ${SBATCH_ACCOUNT}, 1 core, 16 GB, 12 h); waiting"
  images_submit ||
    fail "images: Slurm job ${slurm_job:--} ${slurm_state} (see ${dir}.images-*.out)"
  log "images: Slurm job ${slurm_job} ${slurm_state}"
  images=FALSE
  images_only_done=TRUE
fi
if [[ "${images_only}" == TRUE && "${dry_run}" != "1" ]]; then
  rm -rf "${dir:?}/docker-docs"
  git clone -q "git@${private_host}:jeksterslab-psu/docker-docs.git" "${dir}/docker-docs" ||
    fail "cannot download jeksterslab-psu/docker-docs"
  log "images only: docker-docs $(git -C "${dir}/docker-docs" rev-parse --short=8 HEAD)"
fi
if [[ "${images}" == TRUE && "${dry_run}" != "1" ]] &&
  { [[ "${images_only}" == TRUE ]] ||
    grep -qx docker-docs < <(printf '%s\n' "${projects[@]}"); }; then
  notes="${dir}/docker-docs/.setup/notes"
  [[ -d "${sif_dir}" ]] || fail "images: no ${sif_dir} on this machine"
  grep -q 'SIF_DIR:-' "${notes}/run-def.sh" ||
    fail "images: docker-docs run-def.sh does not take SIF_DIR"
  # Stage in <work>/tmp (on Roar: scratch), not in ~/work: the storage
  # quota there once stopped a build ("disk quota exceeded", 2026-12-23).
  # Only a finished image moves into ${sif_dir}.
  # The temporary build files (an unpacked image: several hundred thousand
  # files) go to the node's local disk in a Slurm job: scratch has a limit on
  # the number of files, which stopped the next build. BUILD_BASE overrides.
  stage="${work}/tmp/sif-staging-$(date +%Y%m%d-%H%M%S)"
  build_base="${work}/tmp/apptainer"
  [[ -n "${SLURM_JOB_ID:-}" ]] &&
    build_base="${TMPDIR:-/tmp}/apptainer-${USER}-${SLURM_JOB_ID}"
  build_base="${BUILD_BASE:-${build_base}}"
  mkdir -p "${stage}" "${build_base}"
  log "images: temporary build files in ${build_base}"
  log "images: building on one core into ${stage}"
  # In a Slurm job the allocation limits the cores, and core 0 may not be in it
  pin=(taskset -c 0)
  [[ -n "${SLURM_JOB_ID:-}" ]] && pin=()
  # apptainer build applies APPTAINER_BIND in %post, where the mount fails
  (cd "${notes}" && SIF_DIR="${stage}" BUILD_BASE="${build_base}" \
    env -u APPTAINER_BIND nice -n 19 "${pin[@]}" bash run-def.sh) ||
    fail "images: run-def.sh (staging kept: ${stage})"
  # --vanilla from /: a project's .Rprofile (e.g., rProject's .library)
  # must not hide the rProject in the image
  for f in docs.sif docs-plus.sif; do
    in_image="$(cd / && apptainer exec "${binds[@]}" "${stage}/${f}" Rscript --vanilla -e \
      'cat(as.character(packageVersion("rProject")))')"
    log "images: ${f} has rProject ${in_image}"
    [[ "${in_image}" == "${version}" ]] ||
      fail "images: ${f} has rProject ${in_image}, not ${version} (staging kept: ${stage})"
  done
  apptainer exec "${binds[@]}" "${stage}/docs-plus.sif" bash -c \
    'command -v mplus && test ! -e /usr/src/local/src && echo "installer removed"' ||
    fail "images: docs-plus.sif check (staging kept: ${stage})"
  for f in docs.sif docs-plus.sif; do
    why=""
    grep -q '[0-9]' <<< "$(fuser "${sif_dir}/${f}" 2>/dev/null)" && why="open on $(hostname)"
    while read -r job; do
      [[ -z "${job}" ]] && continue
      script="$(scontrol show job "${job}" 2>/dev/null | sed -n 's/^ *Command=//p')"
      if script_uses "${script}" "${f}"; then
        why="Slurm job ${job}"
      fi
    done < <(squeue -u "${USER}" -h -o '%i' 2>/dev/null || true)
    if [[ -n "${why}" ]]; then
      log "images: ${f} is in use (${why}); the new one stays in ${stage}"
      built+=" ${f}:staged"
    else
      # the staging folder is on another file system, where mv is a copy: a
      # job that starts meanwhile would read half an image. Copy under another
      # name next to the image, then rename (one step, on one file system)
      if ! cp -f "${stage}/${f}" "${sif_dir}/.${f}.new.$$"; then
        rm -f "${sif_dir}/.${f}.new.$$"
        fail "images: ${f} could not be copied to ${sif_dir} (staging kept: ${stage})"
      fi
      mv -f "${sif_dir}/.${f}.new.$$" "${sif_dir}/${f}"
      rm -f "${stage}/${f}"
      log "images: ${f} replaced"
      built+=" ${f}:replaced"
    fi
  done
  rmdir "${stage}" 2>/dev/null || true
  # run-def.sh removes its build files; the folder goes when nothing is left
  rmdir "${build_base}" 2>/dev/null || true
fi

if [[ -n "${BUILD_DOCS_CHILD:-}" ]]; then
  [[ -z "${built}" ]] || log "Images:${built}"
  exit 0
fi
log "summary"
echo "| Project | Pushed | Make Project | Docker Build and Push [multi] | Result |"
echo "|---|---|---|---|---|"
[[ ${#summary[@]} -gt 0 ]] && printf '%s\n' "${summary[@]}"
[[ -n "${built}" ]] && echo "Images:${built}"
[[ -z "${images_only_done:-}" ]] || echo "Images: see the Slurm job's lines above"
cd "${work}"
rm -rf "${dir:?}"
log "done; downloads removed; log: ${log_file}"
