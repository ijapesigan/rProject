#!/usr/bin/env bash
#SBATCH --nodes=1
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=1

# The Slurm job of pub.sh (rProject only): check and publish one project.
# pub.sh submits it; it is not run by hand. The settings come from the
# environment (sbatch --export):
#
#   PUB_PROJECT      the private clone to publish (a folder)
#   PUB_SET          lib | cran | devel | docker
#   PUB_IMAGE        the Apptainer image
#   PUB_RESULT       the result file pub.sh reads: "pushed <sha> <tag>
#                    <minutes>", "skipped <minutes>" (nothing to commit), or
#                    "failed <step> <minutes>"
#   CLEAN            1 (default): make clean first
#   CLEAN_VIGNETTES  1: also remove the precompiled vignettes, so they are
#                    knitted again (default 0: kept)
#
# Steps: [make clean], make project, then per set
#   lib, docker:          make lint
#   cran, devel:          make build (R CMD check, RCMDCHECK_ERROR_ON=warning),
#                         make docs
# then the secret scan and make auto's steps (clone.sh, Public(), Lock(),
# commit "Automated build.", push, tag v<version> if new). The export with
# nothing to commit is "skipped", not a failure. latex, pkgdown, quarto, and
# coverage are not built here: the public CI builds them after make clean,
# and the export carries none of them.

set -Eeuo pipefail

project="${PUB_PROJECT:?}"
set_name="${PUB_SET:?}"
image="${PUB_IMAGE:?}"
result="${PUB_RESULT:?}"
start=${SECONDS}
step="start"

minutes() {
  echo "$(((SECONDS - start) / 60))min"
}
on_exit() {
  local code=$?
  if [[ ${code} -ne 0 ]]; then
    echo "failed ${step} $(minutes)" > "${result}"
  fi
}
trap on_exit EXIT

# ~/work is a symlink on some machines: bind its target, so that git in the
# container finds the SSH keys; /scratch/ibp5092 on Roar
binds=(-B "${HOME}/work:$(readlink -f "${HOME}/work")")
if [[ -d /scratch/ibp5092 ]]; then
  binds+=(-B /scratch/ibp5092)
fi
run() {
  apptainer exec "${binds[@]}" "${image}" "$@"
}

# make all is serial: one thread per library, one make job
export OMP_NUM_THREADS=1 OPENBLAS_NUM_THREADS=1 MKL_NUM_THREADS=1
export OPENBLAS_CORETYPE="${OPENBLAS_CORETYPE:-Haswell}"
export MAKEFLAGS=-j1
export NOT_CRAN=true
# R CMD check (Build()) fails on a warning, not only on an error
export RCMDCHECK_ERROR_ON="${RCMDCHECK_ERROR_ON:-warning}"

cd "${project}"
echo "pub-job: ${project} ($(git log -1 --format='%h %s')); image ${image}"

if [[ ! -f Makefile || ! -f .setup/scripts/make-project.R ]]; then
  step="Template"
  run Rscript -e "rProject::Template(\"${PWD}\")"
fi

if [[ "${CLEAN:-1}" == "1" ]]; then
  step="make clean"
  run make clean
  if [[ "${CLEAN_VIGNETTES:-0}" == "1" && -d .setup/vignettes ]]; then
    while IFS= read -r -d '' orig; do
      rm -f "vignettes/$(basename "${orig}" .orig)"
    done < <(find .setup/vignettes -maxdepth 1 -type f -name '*.orig' -print0)
  fi
  rm -rf vignettes/session.Rmd vignettes/vignettes.bib
fi

step="make project"
run make project

case "${set_name}" in
  lib | docker)
    step="make lint"
    run make lint
    ;;
  cran | devel)
    step="make build"
    run make build
    step="make docs"
    run make docs
    ;;
  *)
    step="set ${set_name}"
    false
    ;;
esac

step="secret scan"
run make secretscan

# make auto's steps, with "nothing to commit" as a skip
step="clone.sh"
bash .setup/scripts/clone.sh
step="Public()"
run Rscript -e "rProject::Public(\"${PWD}\")"
step="Lock()"
run Rscript -e "rProject::Lock(\"${PWD}\")"
git add --all
lost="$(git diff --cached --name-only --diff-filter=D -- .github/workflows)"
if [[ -n "${lost}" ]]; then
  step="workflows deleted"
  echo "pub-job: the push would delete workflows: ${lost}" >&2
  false
fi
if git diff --cached --quiet; then
  echo "pub-job: nothing to commit"
  echo "skipped $(minutes)" > "${result}"
  exit 0
fi
step="push"
git commit -q -m "Automated build."
sha="$(git rev-parse HEAD)"
git push -q origin main
version="$(sed -n 's/^Version: *//p' DESCRIPTION 2> /dev/null || true)"
tag="-"
if [[ -n "${version}" ]] &&
  ! git rev-parse -q --verify "refs/tags/v${version}" > /dev/null; then
  step="tag"
  git tag -a "v${version}" -m "v${version}"
  git push -q origin "v${version}"
  tag="v${version}"
fi
echo "pushed ${sha} ${tag} $(minutes)" > "${result}"
echo "pub-job: pushed ${sha:0:8} ${tag} ($(minutes))"
