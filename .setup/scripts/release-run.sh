#!/usr/bin/env bash

# Run a project's .sim/make.sh on a copy of the project, and say what it did.
# rProject only. The one path to a public repository: pub.sh, build-docs.sh,
# and build-rproject.sh call it and have no git push of their own.
#
#   bash .setup/scripts/release-run.sh <copy> <image> <output file>
#
#   <copy>         the project to build (a clone of its private repository)
#   <image>        the Apptainer image (make.sh's SIF). Not passed when the copy
#                  pins its image (.sif/pull.sh with a digest, and a make.sh
#                  that reads it): make.sh then uses the pinned image
#   <output file>  the output of make.sh (the Slurm job's, or the run's)
#   PUSH=0         make all only: nothing is pushed (make.sh's PUSH)
#   CLEAN=1        make.sh's CLEAN (make clean, and the vignettes knitted again)
#   BUILD=host     run make.sh here, not as a Slurm job
#   JOB_NAME       the job's name (default: the folder's name)
#   CPUS           the job's --cpus-per-task (1)
#   MEM, TIME      the job's --mem and --time; not given, the "#SBATCH" lines of
#                  make.sh hold (the project's own; the template: 4G, 06:00:00)
#   SBATCH_ARGS    more sbatch options, e.g. "--partition=basic"
#   SBATCH_ACCOUNT the job's account (slurm.sh has the default)
#
# make.sh is the copy's own .sim/make.sh; a copy without one gets rProject's
# (inst/template/once/sim-make.sh). Where sbatch exists the run is a Slurm job
# that this script waits for; elsewhere make.sh runs here.
#
# It prints one line, and fails only on "failed":
#   pushed <sha> <tag or ->   make release committed and pushed
#   skipped                   the export had nothing to commit
#   built                     PUSH=0: make all passed
#   failed <make target, "slurm", or ->   "slurm": the job did not run to
#                             its end (cancelled, the account has no minutes,
#                             out of time); the output file's last line says

set -Eeuo pipefail

if [[ $# -ne 3 ]]; then
  sed -n '6,22p' "$0" >&2
  exit 2
fi
copy="$(readlink -f "$1")"
image="$2"
out="$3"
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
root="${RELEASE_RUN_ROOT:-${root}}"
# slurm.sh sets these; named here for a shellcheck that does not follow sources
slurm_job=""
slurm_state=""
# shellcheck source=.setup/scripts/slurm.sh disable=SC1091
source "${root}/.setup/scripts/slurm.sh"

make_sh="${copy}/.sim/make.sh"
if [[ ! -f "${make_sh}" ]]; then
  make_sh="${root}/inst/template/once/sim-make.sh"
fi
if [[ ! -d "${copy}" || ! -f "${make_sh}" || ! -f "${image}" ]]; then
  echo "failed -"
  exit 1
fi

before="$(git -C "${copy}" rev-parse HEAD 2> /dev/null || true)"
export PROJECT="${copy}" PUSH="${PUSH:-1}"
# a pinned project (a manuscript, a talk) is built with its pinned image
pin='docker://[A-Za-z0-9_./-]+@sha256:[0-9a-f]{64}'
if grep -qE "${pin}" "${copy}/.sif/pull.sh" 2> /dev/null &&
  grep -q -e '--file' "${make_sh}"; then
  unset SIF
else
  export SIF="${image}"
fi
code=0
if [[ "${BUILD:-}" != "host" ]] && command -v sbatch > /dev/null 2>&1; then
  read -r -a sbatch_args <<< "${SBATCH_ARGS:-}"
  # memory and time are the project's (make.sh), unless given
  [[ -z "${MEM:-}" ]] || sbatch_args+=("--mem=${MEM}")
  [[ -z "${TIME:-}" ]] || sbatch_args+=("--time=${TIME}")
  # a job that did not complete (cancelled, no minutes) is a failure
  slurm_wait --export=ALL --job-name="${JOB_NAME:-$(basename "${copy}")}" \
    --cpus-per-task="${CPUS:-1}" \
    --output="${out}" --error="${out}" "${sbatch_args[@]}" "${make_sh}" \
    > /dev/null 2>&1 || code=$?
else
  nice -n 19 bash "${make_sh}" > "${out}" 2>&1 || code=$?
fi

if [[ ${code} -eq 0 ]]; then
  if [[ "${PUSH}" == "0" ]]; then
    echo "built"
    exit 0
  fi
  after="$(git -C "${copy}" rev-parse HEAD)"
  subject="$(git -C "${copy}" log -1 --format=%s)"
  if [[ "${after}" == "${before}" || "${subject}" != "Automated build." ]]; then
    echo "failed -"
    exit 1
  fi
  tag="$(git -C "${copy}" describe --tags --exact-match HEAD 2> /dev/null || echo "-")"
  echo "pushed ${after} ${tag}"
  exit 0
fi
target="$(grep -o -E 'make: \*\*\* \[[^]]*\]' "${out}" 2> /dev/null | tail -n 1 |
  sed -E 's/.*[: ]([A-Za-z0-9_.-]+)\]$/\1/' || true)"
# make auto's git commit stops make when the export changed nothing
if [[ "${target}" == "auto" ]] &&
  grep -q -E 'nothing (added )?to commit' "${out}" 2> /dev/null; then
  echo "skipped"
  exit 0
fi
# the job itself: cancelled, an account without minutes, out of time
case "${slurm_state}" in
  "" | COMPLETED | FAILED) ;;
  *)
    echo "slurm: job ${slurm_job:--} ${slurm_state}" >> "${out}"
    target="slurm"
    ;;
esac
echo "failed ${target:--}"
exit 1
