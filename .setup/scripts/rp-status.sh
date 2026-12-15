#!/usr/bin/env bash
# the variables come from rp-common.sh, which CI's ShellCheck does not follow
# shellcheck disable=SC1091,SC2154
# Report the private and public repositories of projects (repo-status.sh),
# by short name or set. Read-only.
# Usage: bash .verify/.setup/scripts/rp status [name|set ...]
#   name  a project folder, or its short name (processLM for devel-processLM)
#   set   cran, devel, man, lib, talk, docker, all
#   none  the projects named in .setup/ai/handoff.md
set -Eeuo pipefail

# shellcheck source=rp-common.sh
source "$(dirname "${BASH_SOURCE[0]}")/rp-common.sh"

# the folder of one short name; fails when none or several match
resolve() {
  local name="$1" d base
  local found=()
  if [[ -f "${work}/${name}/.setup/scripts/project.R" ]]; then
    echo "${name}"
    return 0
  fi
  for d in "${work}"/*/; do
    base="$(basename "${d}")"
    [[ -f "${d}.setup/scripts/project.R" ]] || continue
    if [[ "${base#*-}" == "${name}" || "${base,,}" == "man${name,,}" ]]; then
      found+=("${base}")
    fi
  done
  if [[ ${#found[@]} -ne 1 ]]; then
    echo "rp status: '${name}' names ${#found[@]} projects ${found[*]:-}" >&2
    return 1
  fi
  echo "${found[0]}"
}

projects=()
for arg in "$@"; do
  if [[ ! "${arg}" =~ ^[A-Za-z0-9][A-Za-z0-9._-]*$ ]]; then
    echo "rp status: not a project or set: ${arg}" >&2
    exit 2
  fi
  case "${arg}" in
    cran | devel | man | lib | talk | docker | all)
      for d in "${work}"/*/; do
        base="$(basename "${d}")"
        [[ -f "${d}.setup/scripts/project.R" ]] || continue
        type="$(sed -n 's/^type <- "\(.*\)".*/\1/p' \
          "${d}.setup/scripts/project.R" | head -n 1)"
        if [[ "${arg}" == "all" || "${type}" == "${arg}" ||
          "${base}" == "${arg}-"* ]]; then
          projects+=("${base}")
        fi
      done
      ;;
    *)
      name="$(resolve "${arg}")"
      projects+=("${name}")
      ;;
  esac
done

if [[ $# -gt 0 && ${#projects[@]} -eq 0 ]]; then
  echo "rp status: no projects in: $*" >&2
  exit 1
fi

# SET, DRIFT, and WRITE are cleared: this command only reads
SET="" DRIFT="" WRITE="" RP_ROOT="${root}" \
  bash "${template}/repo-status.sh" ${projects[@]+"${projects[@]}"}
