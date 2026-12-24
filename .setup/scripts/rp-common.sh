#!/usr/bin/env bash
# Shared by the rp-*.sh scripts; sourced, not run.
# src: the clone or project that holds this file (RP_SRC, set by rp, when the
#   scripts run from a copy).
# root: rProject (src without a trailing /.verify).
# work: the folder of the projects.
# project: the project of the current folder (searched upward), else rProject;
#   fallback is 1 when it is rProject only because none was found.

# the variables are used by the sourcing script
# shellcheck disable=SC2034
{
  src="${RP_SRC:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)}"
  root="${src%/.verify}"
  work="$(dirname "${root}")"
  template="${src}/inst/template/package/dot-setup/scripts"
  project="$(pwd)"
  fallback=0
  while [[ ! -f "${project}/.setup/scripts/project.R" ]]; do
    if [[ "${project}" == "/" || -z "${project}" ]]; then
      project="${root}"
      fallback=1
      break
    fi
    project="$(dirname "${project}")"
  done
  # inside the clone, the project is the folder that holds it
  project="${project%/.verify}"
}

# The type in project.R of the project (package, man, review, ...).
project_type() {
  sed -n 's/^type <- "\(.*\)".*/\1/p' "${project}/.setup/scripts/project.R" |
    head -n 1
}

# The project's files that differ from .verify (edited, new, deleted), without
# what make and the template write. Read-only: git diff refreshes the index it
# reads with the project's file times (GIT_OPTIONAL_LOCKS does not stop it), and
# the next pull would then rewrite every file of the clone, so it gets a copy.
changed_files() {
  local f base
  local git=(git -c core.fileMode=false --git-dir="${project}/.verify/.git"
    --work-tree="${project}")
  local folders=(.setup/ai .setup/logs .setup/scripts .setup/cpp
    .setup/vignettes .setup/latex/'*.Rtex' R tests inst)
  [[ -d "${project}/.verify/.git" ]] || return 0
  (
    cd "${project}" || exit 1
    index="$(mktemp)"
    trap 'rm -f "${index:?}"' EXIT
    cp "${project}/.verify/.git/index" "${index}"
    export GIT_OPTIONAL_LOCKS=0 GIT_INDEX_FILE="${index}"
    "${git[@]}" diff --name-only HEAD
    "${git[@]}" ls-files --others -- "${folders[@]}"
  ) | sort -u | while IFS= read -r f; do
    base="${f##*/}"
    case "${f}" in
      project.Rproj | NAMESPACE | man/* | README.md | */bib.bib | *.rda | \
        */.gitkeep | .setup/latex/pdf/* | .setup/latex/figures/*) continue ;;
      .setup/scripts/*)
        # a copy that the template writes
        compgen -G "${src}/inst/template/*/dot-setup/scripts/${base}" \
          > /dev/null && continue
        ;;
      R/*)
        # a copy of a library's file
        compgen -G "${project}/.setup/r-dependencies/*/${base}" \
          > /dev/null && continue
        ;;
    esac
    echo "${f}"
  done
}
