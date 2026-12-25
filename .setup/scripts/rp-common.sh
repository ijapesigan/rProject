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

# Before a job that clones or unpacks many files: the scratch folder limits
# the number of files (Roar: 1,000,000), and a job that hits it fails with
# "disk quota exceeded". Read as the quota line of rp start reads it: the line
# of check_storage_quotas for the folder, "<folder> <GB> (<%>) <files> (<%>)".
# The limit is RP_FILE_LIMIT or, since the report does not print it, the
# roundest number that gives the percent. With fewer than RP_FREE_FILES
# (100,000) files free it prints one line and returns 1. Silent, and 0, where
# there is no check_storage_quotas, no such folder, or no line to read.
free_files_check() {
  local folder="${RP_SCRATCH:-/scratch/${USER:-}}"
  local least="${RP_FREE_FILES:-100000}" line="" used="" percent="" limit free
  [[ -d "${folder}" ]] || return 0
  command -v check_storage_quotas > /dev/null 2>&1 || return 0
  line="$(check_storage_quotas 2> /dev/null |
    awk -v f="${folder}" '$1 == f {
      gsub(/[(%)]/, " ")
      print $(NF - 1), $NF
    }' || true)"
  read -r used percent <<< "${line}" || true
  [[ "${used}" =~ ^[0-9]+$ && "${percent}" =~ ^[0-9]+$ ]] || return 0
  limit="${RP_FILE_LIMIT:-}"
  if [[ ! "${limit}" =~ ^[0-9]+$ ]]; then
    [[ $((10#${percent})) -gt 0 ]] || return 0
    limit="$(awk -v u="${used}" -v p="${percent}" 'BEGIN {
      x = u * 100 / p
      n = length(sprintf("%d", x))
      for (d = 1; d < n; d++) {
        m = 10 ^ (n - d)
        r = int(x / m + 0.5) * m
        if (r > 0 && u * 100 / r >= p - 0.5 && u * 100 / r <= p + 0.5) {
          x = r
          break
        }
      }
      printf "%d", x
    }')"
  fi
  free=$((10#${limit} - 10#${used}))
  [[ ${free} -ge 0 ]] || free=0
  [[ ${free} -lt ${least} ]] || return 0
  echo "${folder} has ${free} files free of ${limit}" \
    "(fewer than ${least}): rp tmp-clean, then run it again"
  return 1
}
