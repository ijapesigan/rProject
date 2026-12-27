#!/usr/bin/env bash

# Publish a set of projects from their private repositories, each with its
# own .sim/make.sh ("pub <set>"). rProject only; run on the host of the local
# machine (it needs SSH, gh, apptainer; sbatch where there is Slurm):
#
#   bash .setup/scripts/pub.sh [--dry-run] [--bib-only] <set> [project ...]
#
#   <set>       lib | cran | devel | docker | rproject | sif | all
#               (all: docker, lib, devel, cran, then sif, one after another)
#   project     only these (default: the projects whose private repository
#               changed a published file since the public repository's last
#               commit)
#   --dry-run   list the projects that would be built, then stop
#   --bib-only  lib only: rebuild rProject's bibliographies, no lib release
#   ALL=1       every project of the set
#   CLEAN=0     no make clean first (default CLEAN=1)
#   CLEAN_VIGNETTES=1  also knit the precompiled vignettes again (make.sh's
#               CLEAN=1)
#   MAX=<n>     at most n jobs at once (Slurm singleton slots); default: all
#               jobs queued at once, and Slurm schedules them
#   MEM, TIME   memory and time per job (default: the "#SBATCH" lines of each
#               project's .sim/make.sh; the template has 4G and 06:00:00)
#   SBATCH_ARGS more sbatch options, e.g. "-p debug"
#   SBATCH_ACCOUNT the jobs' account (slurm.sh has the default; the keyword
#               takes "on <account>")
#   IMAGE       the image (default ~/work/sif/docs.sif)
#   SKIP        more projects to leave out (space-separated)
#   FORCE=1     sif: build even while Slurm jobs of this user run
#
# Agents start it detached, so it survives a disconnect or the end of the
# session:
#   setsid nohup bash .setup/scripts/pub.sh <set> > /dev/null 2>&1 < /dev/null &
# The log is <work>/tmp/YYYY-MM-DD-pub-<set>.log; the status file next to it
# (.status) says "running <pid> <host> <start>", then "done <time>" or
# "STOPPED <time>: <reason>". One run per set at a time. The script prints
# one line at the end; read the log with grep or tail. Each job's output is
# <work>/tmp/YYYY-MM-DD-pub-<set>/<project>.out (make.sh's).
# That folder (the clones and the jobs' outputs) is throwaway: it is in
# <work>/tmp, where the Slurm jobs of make.sh find it (in a Slurm job that runs
# make.sh itself, BUILD=host or no sbatch: on the node's local disk), and a run
# that ends well removes it, leaving the log and the status file. A run that
# stops keeps it, with an OWNER file, and names it in its one line and in the
# status file ("folder kept: <folder>"). A run that builds stops before its
# clones when the scratch folder has fewer than 100,000 files free
# (rp-common.sh, free_files_check).
#
# The projects of a set come from .setup/ai/repos.md (make status): the
# folder prefix (lib-, cran-, devel-, docker-), with a public repository
# (checked with gh, not from the snapshot's flags). Left out:
# cran-metaMixture (no public repository) and
# docker-manemotionmultipletimescales (published with its project).
#
# Per selected project: a clone of the private repository; then the clone's
# .sim/make.sh (release-run.sh): make project, then make release (make all,
# the secret scan, make auto). This script has no git push of its own: the
# one push is make auto's, in make.sh. For cran and devel, R CMD check stops
# the build on a warning. The export with nothing to commit is "skipped", not
# a failure. Then: Make Project on each pushed commit;
#   lib     the entries in the public lib-*, rProject's Make Project and
#           Compile LaTeX (rProject Daily), and the entries in bib.bib on
#           main and latex (gh starts both workflows as ijapesigan, gh-as.sh:
#           that login must exist, with actions:write on
#           ijapesigan/rProject; the active login does not change)
#   docker  Docker Build and Push [multi]
#   cran, devel  Make Project (make all)
#   rproject  build-rproject.sh (its own checks, log, and status file)
#   sif     waits for docker-docs's image, then docker-docs's
#           .setup/notes/run-def.sh (docs.sif, docs-plus.sif); refuses while
#           Slurm jobs of this user run (they may use docs.sif)

set -Eeuo pipefail

dry_run=0
bib_only=0
while [[ $# -gt 0 ]]; do
  case "$1" in
    --dry-run)
      dry_run=1
      shift
      ;;
    --bib-only)
      bib_only=1
      shift
      ;;
    *) break ;;
  esac
done
if [[ $# -lt 1 ]]; then
  sed -n '7,27p' "$0" >&2
  exit 2
fi
set_name="$1"
shift
requested=("$@")
case "${set_name}" in
  lib | cran | devel | docker | rproject | sif | all) ;;
  *)
    echo "pub.sh: unknown set ${set_name}" >&2
    exit 2
    ;;
esac
if [[ ${bib_only} -eq 1 && "${set_name}" != lib ]]; then
  echo "pub.sh: --bib-only is for the lib set" >&2
  exit 2
fi

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
# shellcheck source=.setup/scripts/slurm.sh disable=SC1091
source "${root}/.setup/scripts/slurm.sh"
# gh_as: one gh command as the login of a public repository's owner
# shellcheck source=.setup/scripts/gh-as.sh disable=SC1091
source "${root}/.setup/scripts/gh-as.sh"
work="$(dirname "${root}")"
image="${IMAGE:-${HOME}/work/sif/docs.sif}"
gh="$(command -v gh || echo "${HOME}/.local/bin/gh")"
base="${work}/tmp/$(date +%Y-%m-%d)-pub-${set_name}"
# the clones and the jobs' outputs: where the Slurm jobs of make.sh find them;
# on the node's local disk when this is a Slurm job that runs make.sh itself
dir="${base}"
if [[ -n "${SLURM_JOB_ID:-}" ]] &&
  { [[ "${BUILD:-}" == "host" ]] || ! command -v sbatch > /dev/null 2>&1; }; then
  dir="${TMPDIR:-/tmp}/${USER}-${SLURM_JOB_ID}/pub-${set_name}"
fi
log_file="${base}.log"
status_file="${base}.status"
mkdir -p "${work}/tmp"

# one run per set at a time: a status file of any date that says "running",
# with its process alive (or on another host, where it cannot be checked)
for f in "${work}"/tmp/*-pub-"${set_name}".status; do
  [[ -f "${f}" ]] || continue
  read -r state pid host _ < "${f}" || true
  [[ "${state:-}" == running ]] || continue
  if [[ "${host}" != "$(hostname)" ]] || kill -0 "${pid}" 2> /dev/null; then
    echo "pub.sh: another ${set_name} run is running (${f}: $(cat "${f}"))" >&2
    exit 1
  fi
done

# quiet: everything goes to the log; the caller sees one summary line (fd 3)
exec 3>&1
exec >> "${log_file}" 2>&1

log() { echo "[$(date '+%F %T')] $*"; }
reason=""
summary=()
failed=0
fail() {
  reason="$*"
  log "STOPPED: $*"
  exit 1
}
# remove the clones and the outputs: only the folder that this run made (its
# name is checked, and a link is left alone)
remove_dir() {
  case "${dir}" in
    "${work}/tmp/"*"-pub-${set_name}") ;;
    "${TMPDIR:-/tmp}/${USER}-"*"/pub-${set_name}") ;;
    *) return 0 ;;
  esac
  [[ -d "${dir}" && ! -L "${dir}" ]] || return 0
  rm -rf "${dir:?}"
}
finish() {
  local code=$? kept="" keep_until
  local pushed=0 skipped=0 line
  for line in "${summary[@]:-}"; do
    [[ "${line}" == *"| pushed"* ]] && pushed=$((pushed + 1))
    [[ "${line}" == *"| skipped"* ]] && skipped=$((skipped + 1))
  done
  if [[ ${#summary[@]} -gt 0 ]]; then
    log "summary"
    echo "| Project | Result | Time | CI |"
    echo "|---|---|---|---|"
    printf '%s\n' "${summary[@]}"
  fi
  if [[ ${code} -eq 0 ]]; then
    # a good run leaves its log and its status
    remove_dir || true
    echo "done $(date '+%F %T')" > "${status_file}"
    echo "pub ${set_name}: done; ${pushed} pushed, ${skipped} skipped; log: ${log_file}" >&3
  else
    # a stopped run keeps its clones and outputs and names the folder; an
    # empty folder goes
    if [[ -d "${dir}" ]] && ! rmdir "${dir}" 2> /dev/null; then
      keep_until="$(date -d '+7 days' +%F 2> /dev/null || date +%F)"
      printf 'project: rProject\nwhy: pub.sh %s stopped\nuntil: %s\n' \
        "${set_name}" "${keep_until}" > "${dir}/OWNER" || true
      kept="; folder kept: ${dir}"
      log "folder kept: ${dir}"
    fi
    echo "STOPPED $(date '+%F %T'): ${reason:-exit ${code}}${kept}" > "${status_file}"
    echo "pub ${set_name}: STOPPED: ${reason:-exit ${code}}${kept}; ${pushed} pushed; log: ${log_file}" >&3
  fi
}
trap finish EXIT
trap 'reason="hangup"; exit 129' HUP
trap 'reason="interrupted"; exit 130' INT
trap 'reason="terminated"; exit 143' TERM
echo "running $$ $(hostname) $(date '+%F %T')" > "${status_file}"
log "pub ${set_name} (dry run ${dry_run}, CLEAN=${CLEAN:-1}, MAX=${MAX:-none}, account ${SBATCH_ACCOUNT})"

[[ -x "${gh}" ]] || fail "gh not found"

# all: the sets one after another, each with its own log and status
if [[ "${set_name}" == all ]]; then
  [[ ${#requested[@]} -eq 0 ]] || fail "all takes no project"
  flags=()
  [[ ${dry_run} -eq 1 ]] && flags+=(--dry-run)
  for s in docker lib devel cran sif; do
    log "== set ${s}"
    out="$(bash "$0" "${flags[@]}" "${s}")" || fail "set ${s}: ${out}"
    log "${out}"
    summary+=("| ${s} | ${out#pub "${s}": } | | |")
  done
  exit 0
fi

# rproject: build-rproject.sh does the work (verified send, version, check)
if [[ "${set_name}" == rproject ]]; then
  [[ ${dry_run} -eq 0 ]] || {
    log "dry run: would run build-rproject.sh ${image}"
    exit 0
  }
  out="$(bash "${root}/.setup/scripts/build-rproject.sh" "${image}" 2>&1 | tail -1)" ||
    fail "build-rproject.sh: ${out}"
  log "${out}"
  summary+=("| rProject | ${out} | | |")
  exit 0
fi

# scratch limits the number of files: stop before the clones when few are free
if [[ ${dry_run} -eq 0 ]]; then
  # shellcheck source=.setup/scripts/rp-common.sh disable=SC1091
  free="$(source "${root}/.setup/scripts/rp-common.sh" && free_files_check)" ||
    fail "${free:-free_files_check (rp-common.sh) failed}"
fi

# GitHub over SSH: github.com, else the <owner> alias in ~/.ssh/config.
# url.insteadOf is set for this script and its jobs only.
ssh_host() {
  local owner=$1
  if grep -q "Hi ${owner}!" <<< "$(ssh -o BatchMode=yes -T git@github.com 2>&1)"; then
    echo "github.com"
  else
    echo "github-${owner}"
  fi
}
# never wait at a prompt: fail instead
export GIT_TERMINAL_PROMPT=0
# one shared SSH connection for every git call (GitHub drops a quick series
# of new connections: kex_exchange_identification timed out)
export GIT_SSH_COMMAND="${GIT_SSH_COMMAND:-ssh -o BatchMode=yes -o ConnectTimeout=30 -o ControlMaster=auto -o ControlPath=${HOME}/.ssh/cm-pub-%C -o ControlPersist=10m}"
# retry <command ...>: three tries, 30 s then 90 s apart
retry() {
  local i
  for i in 1 2 3; do
    "$@" && return 0
    [[ ${i} -lt 3 ]] && sleep $((i == 1 ? 30 : 90))
  done
  return 1
}
# git_clone <args ...>: a clone retried from an empty folder (the last
# argument)
git_clone() {
  local target="${!#}"
  rm -rf "${target:?}"
  git clone -q "$@" || {
    rm -rf "${target:?}"
    sleep 30
    git clone -q "$@"
  } || {
    rm -rf "${target:?}"
    sleep 90
    git clone -q "$@"
  }
}
private_host="$(ssh_host jeksterslab-psu)"
public_host="$(ssh_host ijapesigan)"
if [[ "${public_host}" != "github.com" ]]; then
  export GIT_CONFIG_COUNT=1
  export GIT_CONFIG_KEY_0="url.git@${public_host}:.insteadOf"
  export GIT_CONFIG_VALUE_0="git@github.com:"
fi
log "SSH: private via ${private_host}, public via ${public_host}"

# run_wait <repo> <workflow> <jq select> <minutes>: wait for the newest
# matching run to complete; prints "<conclusion> <id> <sha>"
run_wait() {
  local repo=$1 workflow=$2 select=$3 minutes=$4 i out
  for ((i = 0; i < minutes * 2; i++)); do
    out="$("${gh}" run list -R "${repo}" --workflow "${workflow}" --limit 20 \
      --json createdAt,headSha,status,conclusion,databaseId \
      --jq "[.[] | select(${select})] | sort_by(.createdAt) | last |
        select(. != null) | \"\(.status) \(.conclusion) \(.databaseId) \(.headSha[0:8])\"" \
      2> /dev/null || true)"
    if [[ "${out}" == completed* ]]; then
      echo "${out#completed }"
      return 0
    fi
    sleep 30
  done
  echo "timeout"
  return 1
}

# dispatch <workflow file>: start a workflow of the public rProject on main, as
# ijapesigan (the active login may only read there); when it does not start,
# prints why and what to do
dispatch() {
  local file=$1 out
  if ! out="$(gh_as ijapesigan workflow run "${file}" \
    -R ijapesigan/rProject --ref main 2>&1)"; then
    echo "$(head -n 1 <<< "${out}"); the ijapesigan login of gh needs" \
      "actions:write on ijapesigan/rProject; then run pub.sh --bib-only lib"
    return 1
  fi
}

# sif: docs.sif from docker-docs's public image, then docs-plus.sif
if [[ "${set_name}" == sif ]]; then
  if [[ "${FORCE:-0}" != "1" ]] && [[ -n "$(squeue -h -u "${USER}" 2> /dev/null || true)" ]]; then
    fail "Slurm jobs of ${USER} run (they may use docs.sif); FORCE=1 to build anyway"
  fi
  result="$(run_wait ijapesigan/docker-docs "Docker Build and Push [multi]" "true" 180)" ||
    fail "docker-docs image: ${result}"
  log "docker-docs image: ${result}"
  [[ "${result}" == success* ]] || fail "docker-docs image: ${result}"
  if [[ ${dry_run} -eq 1 ]]; then
    log "dry run: would build docs.sif and docs-plus.sif"
    exit 0
  fi
  remove_dir
  mkdir -p "${dir}"
  git_clone "git@${private_host}:jeksterslab-psu/docker-docs.git" "${dir}/docker-docs" ||
    fail "cannot clone jeksterslab-psu/docker-docs"
  started=${SECONDS}
  # the temporary build files (an unpacked image: several hundred thousand
  # files) go to the node's local disk in a Slurm job; BUILD_BASE overrides
  if [[ -z "${BUILD_BASE:-}" && -n "${SLURM_JOB_ID:-}" ]]; then
    export BUILD_BASE="${TMPDIR:-/tmp}/apptainer-${USER}-${SLURM_JOB_ID}"
    log "sif: temporary build files in ${BUILD_BASE}"
  fi
  bash "${dir}/docker-docs/.setup/notes/run-def.sh" || fail "run-def.sh"
  summary+=("| docs.sif | built | $(((SECONDS - started) / 60))min | |")
  remove_dir
  exit 0
fi

# the set's projects from repos.md: "<project> <private> <public>"
repos_md="${root}/.setup/ai/repos.md"
[[ -f "${repos_md}" ]] || fail "no ${repos_md} (make status SET=all WRITE=1)"
skip=" docker-manemotionmultipletimescales ${SKIP:-} "
mapfile -t rows < <(
  awk -F'|' -v prefix="${set_name}-" '
    function trim(s) { gsub(/^[ \t]+|[ \t]+$/, "", s); return s }
    index(trim($2), prefix) == 1 { print trim($2), trim($4), trim($5) }
  ' "${repos_md}"
)
[[ ${#rows[@]} -gt 0 ]] || fail "no ${set_name}-* project in repos.md"
projects=()
declare -A private_of public_of
for row in "${rows[@]}"; do
  read -r p priv pub <<< "${row}"
  [[ "${skip}" == *" ${p} "* ]] && continue
  if [[ -z "${pub}" || "${pub}" == none || "${pub}" == - ]]; then
    log "${p}: no public repository; left out"
    continue
  fi
  private_of[${p}]="${priv}"
  public_of[${p}]="${pub}"
  projects+=("${p}")
done
all_projects=("${projects[@]}")
if [[ ${#requested[@]} -gt 0 ]]; then
  for p in "${requested[@]}"; do
    [[ -n "${public_of[${p}]:-}" ]] || fail "${p} is not in the ${set_name} set"
  done
  projects=("${requested[@]}")
fi
if [[ ${bib_only} -eq 1 ]]; then
  projects=()
fi

# local_only <clone>: is the project never published? A review is
# confidential, and public-github.md may say none; repos.md can be older
local_only() {
  local public="$1/.setup/repo/public-github.md"
  grep -q '^type <- "review"' "$1/.setup/scripts/project.R" 2> /dev/null ||
    [[ -f "${public}" && "$(tr -d '[:space:]' < "${public}")" == none ]]
}

# clone each candidate without its blobs, and select it when a file that
# the public export keeps (not ignored by the project's .gitignore files)
# changed since the public repository's newest commit
remove_dir
mkdir -p "${dir}"
selected=()
for p in "${projects[@]}"; do
  pub="${public_of[${p}]}"
  if ! "${gh}" api "repos/${pub}" > /dev/null 2>&1; then
    log "${p}: ${pub} does not exist; left out"
    continue
  fi
  d="${dir}/${p}"
  git_clone --filter=blob:none --no-checkout \
    "git@${private_host}:${private_of[${p}]}.git" "${d}" ||
    fail "cannot clone ${private_of[${p}]}"
  if [[ ${#requested[@]} -eq 0 && "${ALL:-0}" != "1" ]]; then
    since="$("${gh}" api "repos/${pub}/commits?per_page=1" \
      -q '.[0].commit.committer.date' 2> /dev/null || true)"
    if [[ -n "${since}" ]]; then
      mapfile -t ignores < <(git -C "${d}" ls-tree -r --name-only HEAD |
        grep -E '(^|/)\.gitignore$' || true)
      if [[ ${#ignores[@]} -gt 0 ]]; then
        retry git -C "${d}" checkout -q HEAD -- "${ignores[@]}" ||
          fail "${p}: cannot fetch its .gitignore files"
      fi
      changed="$(git -C "${d}" log --since="${since}" --name-only --format= HEAD |
        sort -u | sed '/^$/d')"
      exported=""
      if [[ -n "${changed}" ]]; then
        ignored="$(git -C "${d}" check-ignore --no-index --stdin <<< "${changed}" || true)"
        exported="$(grep -vxF -f <(printf '%s\n' "${ignored}") <<< "${changed}" || true)"
      fi
      if [[ -z "${exported}" ]]; then
        log "${p}: up to date (no published file changed since ${since})"
        rm -rf "${d:?}"
        continue
      fi
      log "${p}: $(wc -l <<< "${exported}") published files changed since ${since}"
    else
      log "${p}: gh cannot read ${pub}'s newest commit; building it"
    fi
  fi
  if [[ ${dry_run} -eq 1 ]]; then
    selected+=("${p}")
    continue
  fi
  # the full clone: a fresh blob-less clone fetches the tree in one batch
  # (a checkout in the --no-checkout clone fetches blob by blob, and hung)
  git_clone --filter=blob:none "git@${private_host}:${private_of[${p}]}.git" "${d}" ||
    fail "cannot clone ${private_of[${p}]}"
  local_only "${d}" && fail "${p}: local only (a review, or a public repository of none)"
  if [[ ! -f "${d}/.setup/repo/public-github.md" ]]; then
    mkdir -p "${d}/.setup/repo"
    echo "${pub}" > "${d}/.setup/repo/public-github.md"
  fi
  selected+=("${p}")
done
log "selected (${#selected[@]}): ${selected[*]:-none}"

if [[ ${dry_run} -eq 1 ]]; then
  remove_dir
  echo "dry run: ${#selected[@]} to build: ${selected[*]:-none}" >&3
  exit 0
fi
if [[ ${#selected[@]} -eq 0 && ${bib_only} -eq 0 ]]; then
  log "nothing to build"
  remove_dir
  exit 0
fi
[[ -f "${image}" ]] || fail "no image ${image}"
# always bind ~/work (a symlink or a folder) and, on Roar, /scratch/ibp5092
binds=(-B "${HOME}/work:$(readlink -f "${HOME}/work")")
if [[ -d /scratch/ibp5092 ]]; then
  binds+=(-B /scratch/ibp5092)
fi
# one run of the project's .sim/make.sh per project (release-run.sh: a Slurm
# job where sbatch exists), all at once; with MAX, singleton slots
# pub-<set>-1..MAX. make.sh does the one push (make release).
export NOT_CRAN=true
# R CMD check (Build()) fails on a warning, not only on an error
export RCMDCHECK_ERROR_ON="${RCMDCHECK_ERROR_ON:-warning}"
k=0
for p in "${selected[@]}"; do
  d="${dir}/${p}"
  # a copy without the Makefile (tier 2): the template files first
  if [[ ! -f "${d}/Makefile" || ! -f "${d}/.setup/scripts/make-project.R" ]]; then
    (cd "${d}" && apptainer exec "${binds[@]}" "${image}" \
      Rscript -e "rProject::Template(\"${d}\")") || fail "${p}: Template()"
  fi
  # CLEAN=1: make clean here (light); make.sh's own CLEAN also knits the
  # precompiled vignettes again, so it is used only with CLEAN_VIGNETTES=1
  job_clean=0
  if [[ "${CLEAN:-1}" == "1" ]]; then
    if [[ "${CLEAN_VIGNETTES:-0}" == "1" ]]; then
      job_clean=1
    else
      (cd "${d}" && apptainer exec "${binds[@]}" "${image}" make clean) ||
        fail "${p}: make clean"
    fi
  fi
  name="${p}"
  args="${SBATCH_ARGS:-}"
  if [[ -n "${MAX:-}" ]]; then
    name="pub-${set_name}-$((k % MAX + 1))"
    args+=" --dependency=singleton"
  fi
  rm -f "${dir}/${p}.result"
  (
    started=${SECONDS}
    res="$(CLEAN=${job_clean} JOB_NAME="${name}" SBATCH_ARGS="${args}" \
      MEM="${MEM:-}" TIME="${TIME:-}" RELEASE_RUN_ROOT="${root}" \
      bash "${root}/.setup/scripts/release-run.sh" "${d}" "${image}" "${dir}/${p}.out" || true)"
    echo "${res:-failed -} $(((SECONDS - started) / 60))min" > "${dir}/${p}.result"
  ) &
  # without Slurm, make.sh runs here: one project at a time
  command -v sbatch > /dev/null 2>&1 || wait
  log "${p}: make.sh started (${name})"
  k=$((k + 1))
done
wait
log "runs finished"
# results; Make Project on each pushed commit, then the set's next workflow
since="$(date -u '+%Y-%m-%dT%H:%M:%SZ')"
pushed=()
for p in "${selected[@]}"; do
  res="$(cat "${dir}/${p}.result" 2> /dev/null || echo "failed (no result) -")"
  log "${p}: ${res}"
  case "${res}" in
    pushed*)
      read -r _ sha tag mins <<< "${res}"
      pushed+=("${p}")
      ci="$(run_wait "${public_of[${p}]}" "Make Project" ".headSha == \"${sha}\"" 120 || true)"
      log "${p}: Make Project ${ci}"
      [[ "${ci}" == success* ]] || failed=$((failed + 1))
      summary+=("| ${p} | pushed ${sha:0:8} ${tag} | ${mins} | Make Project ${ci%% *} |")
      ;;
    skipped*)
      summary+=("| ${p} | skipped (nothing to commit) | ${res#skipped } | |")
      ;;
    *)
      failed=$((failed + 1))
      summary+=("| ${p} | ${res% *} (${dir}/${p}.out) | ${res##* } | |")
      ;;
  esac
done

case "${set_name}" in
  docker | cran | devel)
    workflow="Docker Build and Push [multi]"
    [[ "${set_name}" != docker ]] && workflow="Make Project (make all)"
    for p in "${pushed[@]:-}"; do
      [[ -n "${p}" ]] || continue
      ci="$(run_wait "${public_of[${p}]}" "${workflow}" ".createdAt >= \"${since}\"" 240 || true)"
      log "${p}: ${workflow} ${ci}"
      [[ "${ci}" == success* ]] || failed=$((failed + 1))
      summary+=("| ${p} | | | ${workflow} ${ci%% *} |")
    done
    ;;
  lib)
    if [[ ${failed} -gt 0 ]]; then
      fail "${failed} lib failures; bibliographies not rebuilt"
    fi
    if [[ ${#pushed[@]} -eq 0 && ${bib_only} -eq 0 ]]; then
      log "no lib pushed; bibliographies not rebuilt"
      remove_dir
      exit 0
    fi
    # the entries in the public lib-* now: one per .setup/latex/bib/lib-*.bib entry
    pub_dir="${dir}/public"
    rm -rf "${pub_dir:?}"
    mkdir -p "${pub_dir}"
    expected=0
    for p in "${all_projects[@]}"; do
      GIT_CONFIG_GLOBAL=/dev/null GIT_TERMINAL_PROMPT=0 git clone -q --depth 1 \
        "https://github.com/${public_of[${p}]}.git" "${pub_dir}/${p}" ||
        fail "cannot clone the public ${p}"
      n="$(find "${pub_dir}/${p}/.setup/latex/bib" -maxdepth 1 -name 'lib-*.bib' \
        -exec grep -h '^@' {} + | wc -l)"
      expected=$((expected + n))
    done
    log "public lib-*: ${expected} entries"
    count_bib() {
      "${gh}" api "repos/$1/contents/$3?ref=$2" -H "Accept: application/vnd.github.raw" \
        2> /dev/null | grep -c '^@' || true
    }
    since="$(date -u '+%Y-%m-%dT%H:%M:%SZ')"
    out="$(dispatch make.yml)" ||
      fail "rProject: cannot start Make Project: ${out}"
    out="$(dispatch latex-rproject-daily.yml)" ||
      fail "rProject: cannot start Compile LaTeX (rProject Daily): ${out}"
    sleep 60
    for workflow in "Make Project" "Compile LaTeX (rProject Daily)"; do
      ci="$(run_wait ijapesigan/rProject "${workflow}" ".createdAt >= \"${since}\"" 240)" ||
        fail "rProject ${workflow}: ${ci}"
      log "rProject ${workflow}: ${ci}"
      [[ "${ci}" == success* ]] || fail "rProject ${workflow}: ${ci}"
    done
    main_bib="$(count_bib ijapesigan/rProject main .setup/latex/bib/bib.bib)"
    main_quarto="$(count_bib ijapesigan/rProject main .setup/quarto/bib/quarto.bib)"
    latex_bib="$(count_bib ijapesigan/rProject latex bib.bib)"
    log "entries: lib-* ${expected}; main bib.bib ${main_bib}, quarto.bib ${main_quarto}; latex bib.bib ${latex_bib}"
    for n in "${main_bib}" "${main_quarto}" "${latex_bib}"; do
      [[ "${n}" -eq "${expected}" ]] ||
        fail "a bibliography has ${n} entries, the public lib-* have ${expected}"
    done
    summary+=("| rProject bib.bib | ${expected} entries | | main, quarto, latex |")
    ;;
esac

if [[ ${failed} -gt 0 ]]; then
  fail "${failed} failures"
fi
remove_dir
log "done; clones removed"
