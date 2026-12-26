#! /bin/bash
#SBATCH --job-name=make
#SBATCH --nodes=1
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=1
#SBATCH --mem=4G
#SBATCH --time=06:00:00
#SBATCH --output=make.out
#SBATCH --error=make.err
CLEAN_DATA_FILES=${CLEAN_DATA_FILES:-""}

###############################################################################
# Written once by rProject::Template() (inst/template/once/sim-make.sh);
# Conform() flags a copy that differs. The values of the two lines
# "#SBATCH --mem" and "#SBATCH --time" above are the project's own: set them
# to what this project's build needs (Conform() ignores them, and the keyword
# builds use them unless MEM or TIME is given). The line "CLEAN_DATA_FILES="
# is the project's own too: between its quotes, the outputs of the data
# scripts that are outside the folders CLEAN_DATA=1 knows (see below).
#
# Every project type (package, talk, lib, docker) has one.
#
# Usage (on the submit node, from .sim/):
#   sbatch make.sh                         # build and publish the project
#   SBATCH_ACCOUNT=<account> sbatch make.sh  # under another Slurm account
#   PUSH=0 sbatch make.sh                  # make all only; nothing is pushed
#   FRESH=1 sbatch make.sh                 # publish a fresh private clone
#   CLEAN=1 sbatch make.sh                 # a clean build: the package,
#                                          # documents, and sites from the
#                                          # start. Saved results and fits
#                                          # are KEPT: no model is refitted
#   CLEAN=1 CLEAN_DATA=1 sbatch make.sh    # clean results: also remove the
#                                          # saved results, so every data
#                                          # script runs again (slow)
#   PROJECT=/path/to/clone sbatch make.sh  # build another copy
#   SBATCH_JOB_NAME=<name> sbatch make.sh  # name the job from the queue on
#
# Description:
#   A publish: make upgrade (the newest rProject), then make release (make
#   all, the secret scan, make auto), which stops at the first failure.
#   PUSH=0: make project (the rProject of the lock, or the installed one;
#   nothing is upgraded), then make all. The job first says, in a block
#   "This job:", what it rebuilds, what it keeps, and whether it publishes;
#   its last lines repeat the rProject version ("rProject <old> -> <new>",
#   or "(unchanged)"). The rProject of a build comes from
#   .setup/scripts/rproject.lock (make project installs it into .library),
#   not from the image: a new image does not move it; make upgrade does. The job
#   waits in the queue as "make" and takes the project folder's name when it
#   starts (squeue). A name given with SBATCH_JOB_NAME= (read by sbatch, so
#   it shows in the queue too; it combines with the settings below, as
#   SBATCH_JOB_NAME=<name> PUSH=0 sbatch make.sh) or sbatch -J is kept.
#   make all is serial, so one CPU and one BLAS thread keep the CPU busy;
#   more CPUs would sit idle. After a run, check with seff <jobid>, and set
#   --mem to the peak plus 10%.
#
# Settings (environment variables):
#   PROJECT      the project folder (default: the folder above .sim/)
#   SIF          the image file; given, it is used as it is. Default: the
#                image a script in .sif/ of PROJECT declares:
#                - .sif/pull.sh (written by "rp sif-pin"), which pins a
#                  published image by digest, never by a tag
#                  (docker://<namespace>/<name>@sha256:<digest>): the image
#                  file is <folder>/<name>-<the first 12 characters of
#                  the digest>.sif, so each pin has its own file; pull.sh
#                  names the folder (~/work/sif, or one "rp sif-pin" was
#                  given, such as /scratch/<user>/sif) and the file
#                  ("bash pull.sh --file"). When it
#                  is missing (or was built from another digest: its label
#                  org.opencontainers.image.base.digest), pull.sh makes it:
#                  a link when ${SIF_DIR}/<name>.sif is the pinned image,
#                  else a pull, about 40 minutes for a 4 GB image, within
#                  this job's --time and --mem, with its temporary files
#                  on the node's local disk. A pull.sh without a digest,
#                  or a failed pull, stops the job. No registry is asked;
#                  the pin moves only by "rp sif-pin". While another job
#                  still pulls the image of a new pin, submit with
#                  --dependency=afterok:<pull job>, or let this job pull
#                  too (each pull writes its own file: safe, but twice
#                  the work).
#                - .sif/build.sh (copied from rProject's
#                  inst/template/once/sif-build.sh), for an image that
#                  cannot be published: it builds ${SIF_DIR}/<name>.sif
#                  from .sif/<name>.def. It runs when the image file is
#                  missing or the definition's SHA-256 is not the one in
#                  ${SIF_DIR}/<name>.sif.def.sha256; a failed build stops
#                  the job. pull.sh and build.sh together stop it too.
#                - no script: ${SIF_DIR}/docs.sif, with a message.
#   SIF_DIR      where the image files live (default: ~/work/sif; for a
#                pinned image, the folder its pull.sh names)
#   PUSH=0       make all only: no secret scan, no make auto, and no
#                upgrade of rProject (default: 1)
#   FRESH=1      clone the private repository (.setup/repo/private-github.md
#                of PROJECT) into ${FRESH_DIR}/fresh-<repo>-<job>/ and build
#                that clone, so make auto publishes the pushed state, not the
#                working copy (default: 0)
#   FRESH_DIR    where the fresh clone goes (default: tmp/ next to the
#                project, as for the other host scripts)
#   LIST_DIR     where CLEAN_DATA=1 writes its list (default: tmp/ next to
#                the project)
#   CLEAN=1      make clean (rProject::Clean(): man/, NAMESPACE, README.md,
#                detritus/, .setup/latex/pdf/, the sites, ...; sources, data,
#                and results stay), then remove the generated vignette files
#                (vignettes/<name> for every .setup/vignettes/<name>.orig, so
#                every precompiled vignette is knitted again) and
#                ${CLEAN_FILES}, before make project
#   CLEAN_FILES  more files or folders to remove, relative to PROJECT
#   CLEAN_DATA=1 before make project, remove the outputs of the data scripts:
#                everything in a results/ folder of .setup/data-process/
#                and .setup/data-analysis/, every *.Rds outside it (a
#                folder named not-run/ and a .gitignore are left
#                alone), and data/*.rda when
#                .setup/data-process/ has an .R script; make all runs the
#                scripts again (independent of CLEAN; default: 0). The
#                removed files are listed in ${LIST_DIR}/<date>-<project>-
#                clean-data-<job>.txt; at the end the job names those that
#                no script wrote again (their results are lost here; the
#                private repository may still have them).
#   CLEAN_DATA_FILES  more outputs of the data scripts, which CLEAN_DATA=1
#                removes and lists with the others: files, folders, or
#                patterns, relative to PROJECT, separated by spaces (no
#                space in a name; no absolute path, no ".."). Nothing is
#                guessed: name what a script writes outside results/, for
#                example ".setup/data-private/data.Rds
#                .setup/latex/figures/pdf/*.pdf". Set it in the line
#                "CLEAN_DATA_FILES=" at the top (the project's own), or in
#                the environment for one run.
#                WARNING: this reruns every analysis, which can take hours
#                and more than this job's --time, --mem, and CPUs: raise
#                them first. Private inputs the scripts read must be in the
#                private repository (FRESH=1); a script skips without them.
###############################################################################

set -Eeuo pipefail

PROJECT=${PROJECT:-${SLURM_SUBMIT_DIR:-${PWD}}/..}
PROJECT=$(readlink -f "${PROJECT}")
# name the job after the project, unless sbatch -J gave a name
if [ -n "${SLURM_JOB_ID:-}" ] && [ "${SLURM_JOB_NAME:-make}" = "make" ]; then
  scontrol update JobId="${SLURM_JOB_ID}" JobName="$(basename "${PROJECT}")" ||
    true
fi
# the project's image (before FRESH=1: .sif/ is local, not in the clone)
# the digest an image file was built from (empty: no file, or no label)
SifDigest() {
  if [ -f "$1" ]; then
    apptainer inspect --labels "$1" 2>/dev/null |
      awk '$1 == "org.opencontainers.image.base.digest:" { print $2 }' || true
  fi
}
if [ -z "${SIF:-}" ]; then
  # given, SIF_DIR is exported, so pull.sh and build.sh use it too
  [ -z "${SIF_DIR:-}" ] || export SIF_DIR
  SIF_DIR=${SIF_DIR:-${HOME}/work/sif}
  NAME=$(basename "${PROJECT}")
  PULL=${PROJECT}/.sif/pull.sh
  if [ -f "${PULL}" ] && [ -f "${PROJECT}/.sif/build.sh" ]; then
    echo "Image: .sif/ has pull.sh and build.sh: keep one" >&2
    exit 1
  elif [ -f "${PULL}" ]; then
    REFERENCE=$(grep -oE 'docker://[A-Za-z0-9_./-]+@sha256:[0-9a-f]{64}' \
      "${PULL}" | head -n 1 || true)
    SIF_NAME=$(grep -oE '[A-Za-z0-9_-][A-Za-z0-9_.-]*\.sif' "${PULL}" |
      head -n 1 || true)
    if [ -z "${REFERENCE}" ] || [ -z "${SIF_NAME}" ]; then
      echo "Image: .sif/pull.sh does not pin an image by digest." \
        "Pin it: rp sif-pin ${NAME}" >&2
      exit 1
    fi
    PINNED=${REFERENCE##*@}
    # pull.sh names the folder and the file (it may be purgeable storage)
    if ! grep -q -e '--file' "${PULL}"; then
      echo "Image: .sif/pull.sh is not rProject's (no --file)." \
        "Write it again: rp sif-pin ${NAME}" >&2
      exit 1
    fi
    SIF=$(bash "${PULL}" --file)
    if [ "$(SifDigest "${SIF}")" != "${PINNED}" ]; then
      echo "Image: ${SIF} is missing or is not the pinned image: pull.sh" \
        "(${REFERENCE}; a pull takes about 40 minutes)"
      APPTAINER_TMPDIR=${TMPDIR:-/tmp}/apptainer-${USER}-${SLURM_JOB_ID:-$$}
      mkdir -p "${APPTAINER_TMPDIR}"
      export APPTAINER_TMPDIR
      PULLED=0
      (cd "${PROJECT}/.sif" && env -u APPTAINER_BIND bash pull.sh) ||
        PULLED=$?
      rm -rf "${APPTAINER_TMPDIR}"
      unset APPTAINER_TMPDIR
      if [ "${PULLED}" != "0" ] ||
        [ "$(SifDigest "${SIF}")" != "${PINNED}" ]; then
        echo "Image: the pull failed (exit ${PULLED}), or ${SIF} is not" \
          "the pinned image (${PINNED}). Stopping." >&2
        exit 1
      fi
    fi
  elif [ -f "${PROJECT}/.sif/build.sh" ]; then
    SIF_NAME=$(grep -oE '[A-Za-z0-9_-][A-Za-z0-9_.-]*\.sif' \
      "${PROJECT}/.sif/build.sh" | head -n 1 || true)
    DEF=${PROJECT}/.sif/${SIF_NAME%.sif}.def
    if [ -z "${SIF_NAME}" ] || [ ! -f "${DEF}" ]; then
      echo "Image: .sif/build.sh names no image file, or its definition" \
        "(${DEF}) is missing. Stopping." >&2
      exit 1
    fi
    SIF=${SIF_DIR}/${SIF_NAME}
    STAMP=$(sha256sum < "${DEF}" | awk '{ print $1 }')
    if [ ! -f "${SIF}" ] ||
      [ "$(cat "${SIF}.def.sha256" 2>/dev/null || true)" != "${STAMP}" ]; then
      echo "Image: building ${SIF} from ${DEF} (the image is missing or" \
        "the definition changed)"
      APPTAINER_TMPDIR=${TMPDIR:-/tmp}/apptainer-${USER}-${SLURM_JOB_ID:-$$}
      mkdir -p "${APPTAINER_TMPDIR}"
      export APPTAINER_TMPDIR SIF_DIR
      BUILT=0
      (cd "${PROJECT}/.sif" && env -u APPTAINER_BIND bash build.sh) ||
        BUILT=$?
      rm -rf "${APPTAINER_TMPDIR}"
      unset APPTAINER_TMPDIR
      if [ "${BUILT}" != "0" ] || [ ! -f "${SIF}" ] ||
        [ "$(cat "${SIF}.def.sha256" 2>/dev/null || true)" != "${STAMP}" ]; then
        echo "Image: the build failed (exit ${BUILT}). Stopping." >&2
        exit 1
      fi
    fi
  else
    SIF=${SIF_DIR}/docs.sif
    echo "Image: no .sif/pull.sh or build.sh: the default image, ${SIF}"
  fi
fi
# ~/work is a symlink on some machines: bind its target, so that git in the
# container finds the SSH keys (make auto clones and pushes)
WORK=$(readlink -f "${HOME}/work")
BINDS=(-B "${HOME}/work:${WORK}")
if [ -d /scratch/ibp5092 ]; then
  BINDS+=(-B /scratch/ibp5092)
fi

# one thread per library, one make job
export OMP_NUM_THREADS=1 OPENBLAS_NUM_THREADS=1 MKL_NUM_THREADS=1
export OPENBLAS_CORETYPE=${OPENBLAS_CORETYPE:-Haswell}
export MAKEFLAGS=-j1

LIST_DIR=${LIST_DIR:-$(dirname "${PROJECT}")/tmp}
LIST=$(date +%F)-$(basename "${PROJECT}")-clean-data
LIST=${LIST_DIR}/${LIST}-${SLURM_JOB_ID:-$$}.txt

if [ "${FRESH:-0}" = "1" ]; then
  REPO_FILE="${PROJECT}/.setup/repo/private-github.md"
  if [ ! -f "${REPO_FILE}" ]; then
    echo "FRESH=1: no ${REPO_FILE}" >&2
    exit 1
  fi
  REPO=$(head -n 1 "${REPO_FILE}" | tr -d '[:space:]')
  if [[ ! "${REPO}" =~ ^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$ ]]; then
    echo "FRESH=1: not an OWNER/REPO: ${REPO}" >&2
    exit 1
  fi
  OWNER=${REPO%%/*}
  # the SSH host: github-<owner> when ~/.ssh/config defines that alias
  HOST=github.com
  ALIAS="^Host[[:space:]]+(.*[[:space:]])?github-${OWNER}([[:space:]]|$)"
  if grep -Eqs "${ALIAS}" "${HOME}/.ssh/config"; then
    HOST=github-${OWNER}
  fi
  FRESH_DIR=${FRESH_DIR:-$(dirname "${PROJECT}")/tmp}
  CLONE="${FRESH_DIR}/fresh-${REPO##*/}-${SLURM_JOB_ID:-$$}/${REPO##*/}"
  mkdir -p "$(dirname "${CLONE}")"
  git clone "git@${HOST}:${REPO}.git" "${CLONE}"
  # .setup/repo/ is private: the clone has it only when Overleaf does
  if [ ! -d "${CLONE}/.setup/repo" ]; then
    cp -R "${PROJECT}/.setup/repo" "${CLONE}/.setup/repo"
  fi
  PROJECT=${CLONE}
fi

if [ ! -f "${PROJECT}/Makefile" ]; then
  echo "No Makefile in ${PROJECT}" >&2
  exit 1
fi

cd "${PROJECT}"
COMMIT=$(git log -1 --format='%h %s' 2>/dev/null || true)
echo "Processing: ${PROJECT} (${COMMIT})"
echo "Image: ${SIF}"

# in plain words: what this job rebuilds, what it keeps, what it publishes
echo "This job:"
if [ "${CLEAN:-}" = "1" ]; then
  echo "  package, documents, sites   rebuilt from the start (CLEAN=1)"
else
  echo "  package, documents, sites   built over the last build (CLEAN=0)"
fi
if [ "${CLEAN_DATA:-0}" = "1" ]; then
  echo "  saved results and fits      REMOVED: every data script runs" \
    "again (CLEAN_DATA=1)"
else
  echo "  saved results and fits      KEPT: no model is fitted again" \
    "(CLEAN_DATA=0)"
fi
if [ "${PUSH:-1}" = "0" ]; then
  echo "  public repository           not touched (PUSH=0)"
  echo "  rProject                    not upgraded (PUSH=0)"
else
  echo "  public repository           published: make release (PUSH=1)"
  echo "  rProject                    moved to the newest first (PUSH=1)"
fi
if [ "${CLEAN_DATA:-0}" != "1" ]; then
  echo "For new results from the data: CLEAN=1 CLEAN_DATA=1"
fi

if [ "${CLEAN:-}" = "1" ]; then
  echo "Removing generated files..."
  apptainer exec "${BINDS[@]}" "${SIF}" make clean
  # precompiled vignettes: VignettesPrecompile() knits only missing ones
  if [ -d .setup/vignettes ]; then
    while IFS= read -r -d '' ORIG; do
      VIGNETTE=$(basename "${ORIG}" .orig)
      rm -f "vignettes/${VIGNETTE}"
    done < <(find .setup/vignettes -maxdepth 1 -type f -name '*.orig' -print0)
  fi
  # CLEAN_FILES is a list: split on spaces on purpose
  # shellcheck disable=SC2086
  rm -rf vignettes/session.Rmd vignettes/vignettes.bib ${CLEAN_FILES:-}
fi

if [ "${CLEAN_DATA:-0}" = "1" ]; then
  echo "Removing the outputs of the data scripts..."
  mkdir -p "${LIST_DIR}"
  : > "${LIST}"
  for DIR in .setup/data-process .setup/data-analysis; do
    if [ -d "${DIR}" ]; then
      find "${DIR}" -type f -not -path '*/not-run/*' \
        -not -name .gitignore \( -path '*/results/*' -o -name '*.Rds' \) \
        -print -delete >> "${LIST}"
    fi
  done
  # package data only when a script rebuilds it
  if [ -d .setup/data-process ] && [ -d data ] &&
    [ -n "$(find .setup/data-process -type f -name '*.R' -print -quit)" ]; then
    find data -maxdepth 1 -type f -name '*.rda' -print -delete >> "${LIST}"
  fi
  # the project's own list: split on spaces, patterns expanded, on purpose
  # shellcheck disable=SC2086
  for ITEM in ${CLEAN_DATA_FILES}; do
    case "${ITEM}" in
      /* | .. | ../* | */.. | */../*)
        echo "CLEAN_DATA_FILES: not inside the project, left alone: ${ITEM}"
        continue
        ;;
    esac
    # a pattern that matches nothing, or a file already gone
    [ -e "${ITEM}" ] || [ -L "${ITEM}" ] || continue
    find "${ITEM}" \( -type f -o -type l \) -print -delete >> "${LIST}"
  done
  REMOVED=$(wc -l < "${LIST}")
  echo "CLEAN_DATA=1: removed ${REMOVED} files (${LIST})"
fi

# the first step's standard output is kept for its "rProject ..." line
STEP_OUT=$(mktemp)
trap 'rm -f "${STEP_OUT}"' EXIT
CODE=0
if [ "${PUSH:-1}" = "0" ]; then
  apptainer exec "${BINDS[@]}" "${SIF}" make project | tee "${STEP_OUT}"
  apptainer exec "${BINDS[@]}" "${SIF}" make all || CODE=$?
else
  # a publish moves the project to the newest rProject first
  apptainer exec "${BINDS[@]}" "${SIF}" make upgrade | tee "${STEP_OUT}"
  apptainer exec "${BINDS[@]}" "${SIF}" make release || CODE=$?
fi

# CLEAN_DATA=1: the removed files that no script wrote again
if [ "${CLEAN_DATA:-0}" = "1" ] && [ -s "${LIST}" ]; then
  LOST=()
  while IFS= read -r FILE; do
    [ -e "${FILE}" ] || LOST+=("${FILE}")
  done < "${LIST}"
  if [ "${#LOST[@]}" -gt 0 ]; then
    echo "CLEAN_DATA=1: ${#LOST[@]} of ${REMOVED} removed files were not" \
      "written again:"
    printf '  %s\n' "${LOST[@]}"
  else
    echo "CLEAN_DATA=1: all ${REMOVED} removed files were written again"
  fi
fi
grep -E '^rProject .*(->|\(unchanged\))' "${STEP_OUT}" | tail -n 1 || true
if [ "${CODE}" != "0" ]; then
  exit "${CODE}"
fi

echo "done"
