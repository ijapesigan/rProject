#!/usr/bin/env bash
# the variables come from rp-common.sh, which CI's ShellCheck does not follow
# shellcheck disable=SC1091,SC2154
# Pull the organize-lib inbox and write its table (LibInbox()). Files nothing.
# Usage: bash .verify/.setup/scripts/rp lib-inbox
#   INBOX     the inbox repository (default <work>/organize-lib)
#   LIB_ROOT  the folder with the lib-* clones (default <work>; when a lib-*
#             project of .setup/ai/repos.md is not there, <work>/.clones, where
#             all of them are cloned or refreshed first)
#   IMAGE     default ~/work/sif/docs.sif
set -Eeuo pipefail

# shellcheck source=rp-common.sh
source "$(dirname "${BASH_SOURCE[0]}")/rp-common.sh"

inbox="${INBOX:-${work}/organize-lib}"
lib_root="${LIB_ROOT:-${work}}"
image="${IMAGE:-${HOME}/work/sif/docs.sif}"

if [[ $# -ne 0 || ! -d "${inbox}/inbox" || ! -f "${image}" ]]; then
  echo "usage: rp lib-inbox (needs ${inbox}/inbox and ${image})" >&2
  exit 2
fi

# an incomplete library would call a filed work new: all lib-*, or stop
libs=()
if [[ -z "${LIB_ROOT:-}" && -f "${root}/.setup/ai/repos.md" ]]; then
  mapfile -t libs < <(
    sed -n 's/^| *\(lib-[0-9]*-[0-9]*-[a-z]*\) *|.*/\1/p' "${root}/.setup/ai/repos.md"
  )
fi
absent=0
for lib in "${libs[@]}"; do
  [[ -d "${work}/${lib}" ]] || absent=$((absent + 1))
done
if [[ ${absent} -gt 0 ]]; then
  lib_root="${work}/.clones"
  mkdir -p "${lib_root}" "${work}/tmp"
  git_log="${work}/tmp/$(date +%F)-lib-clones.log"
  for lib in "${libs[@]}"; do
    clone="${lib_root}/${lib}"
    if [[ -d "${clone}/.git" ]]; then
      if ! { git -C "${clone}" fetch -q --depth 1 origin HEAD &&
        git -C "${clone}" reset -q --hard FETCH_HEAD; } >> "${git_log}" 2>&1; then
        echo "lib-inbox: cannot refresh ${lib}; log: ${git_log}" >&2
        exit 1
      fi
    else
      part="$(mktemp -d "${lib_root}/.part.XXXXXX")"
      git clone -q --depth 1 "git@github.com:jeksterslab-psu/${lib}.git" \
        "${part}/clone" >> "${git_log}" 2>&1 && mv "${part}/clone" "${clone}"
      rm -rf "${part:?}"
    fi
    if [[ ! -d "${clone}/.git" ]]; then
      echo "lib-inbox: cannot clone ${lib}; log: ${git_log}" >&2
      exit 1
    fi
  done
  echo "lib-inbox: ${#libs[@]} lib-* clones in ${lib_root}"
fi

if [[ -e "${inbox}/.git" ]]; then
  git -C "${inbox}" pull --quiet --ff-only
fi

# an earlier table may hold the user's edits: never overwrite it
mkdir -p "${inbox}/tables"
out="${inbox}/tables/$(date +%F)-inbox.tsv"
n=2
while [[ -e "${out}" ]]; do
  out="${inbox}/tables/$(date +%F)-inbox-${n}.tsv"
  n=$((n + 1))
done

binds=(-B "${HOME}/work:$(readlink -f "${HOME}/work")")
if [[ -d "/scratch/${USER}" ]]; then
  binds+=(-B "/scratch/${USER}")
fi

apptainer exec "${binds[@]}" "${image}" Rscript --vanilla -e '
a <- commandArgs(trailingOnly = TRUE)
pkgload::load_all(path = a[1], quiet = TRUE)
invisible(x = LibInbox(path = a[2], root = a[3], out = a[4]))
' "${src}" "${inbox}/inbox" "${lib_root}" "${out}"
