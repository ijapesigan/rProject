#!/usr/bin/env bash
# the variables come from rp-common.sh, which CI's ShellCheck does not follow
# shellcheck disable=SC1091,SC2154
# Pull the lib-organize inbox and write its table (LibInbox()). Files nothing.
# Usage: bash .verify/.setup/scripts/rp lib-inbox
#   INBOX     the inbox repository (default <work>/lib-organize)
#   LIB_ROOT  the folder with the lib-* clones (default <work>)
#   IMAGE     default ~/work/sif/docs.sif
set -Eeuo pipefail

# shellcheck source=rp-common.sh
source "$(dirname "${BASH_SOURCE[0]}")/rp-common.sh"

inbox="${INBOX:-${work}/lib-organize}"
lib_root="${LIB_ROOT:-${work}}"
image="${IMAGE:-${HOME}/work/sif/docs.sif}"

if [[ $# -ne 0 || ! -d "${inbox}/inbox" || ! -f "${image}" ]]; then
  echo "usage: rp lib-inbox (needs ${inbox}/inbox and ${image})" >&2
  exit 2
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
