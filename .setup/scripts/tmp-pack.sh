#!/usr/bin/env bash
# Pack the "pack" rows of a list of rp tmp-clean: each folder of <work>/tmp
# becomes a .tar.gz with its list of contents and the sha256 of each file; the
# tar is extracted on the node's local disk and checked (the number of entries,
# every checksum), and only then is the folder removed. A folder that fails a
# check is left alone. rProject only; a Slurm job where sbatch exists.
# Usage: bash tmp-pack.sh <list.tsv> <status.tsv>
#   list.tsv    folder, files, proposal, why (a header line); <work>/tmp is the
#               folder of the list
#   status.tsv  folder, result (packed, FAILED, skipped), entries, note
# The tars go to RP_ARCHIVE (default /scratch/<user>/archive, else
# <work>/archive), in a folder <date>-tmp. On /scratch they are purged like
# every file there: a tar is an undo, not an archive.
set -Eeuo pipefail

list="$1"
status="$2"
tmp="$(cd "$(dirname "${list}")" && pwd)"
archive="${RP_ARCHIVE:-/scratch/${USER}/archive}"
[[ -d "$(dirname "${archive}")" ]] || archive="$(dirname "${tmp}")/archive"
archive="${archive}/$(date +%F)-tmp"
local_dir="${TMPDIR:-/tmp}/${USER}-tmp-pack-${SLURM_JOB_ID:-$$}"
mkdir -p "${archive}" "${local_dir}"
trap 'rm -rf "${local_dir:?}"' EXIT
: > "${status}"

say() {
  printf '%s\t%s\t%s\t%s\n' "$1" "$2" "$3" "$4" >> "${status}"
}
pack_one() {
  local name="$1" src="${tmp}/$1" n_src n_tar
  [[ -d "${src}" ]] || {
    say "${name}" skipped 0 "no such folder"
    return 0
  }
  if command -v squeue > /dev/null 2>&1 &&
    grep -qF -- "${src}" < <(squeue -u "${USER}" -h -o '%Z' 2> /dev/null || true); then
    say "${name}" skipped 0 "a Slurm job runs from it"
    return 0
  fi
  n_src="$(cd "${tmp}" && find "${name}" | wc -l)"
  if ! (cd "${tmp}" && find "${name}" -type f -print0 | sort -z |
    xargs -0 -r sha256sum) > "${archive}/${name}.sha256" 2> "${local_dir}/err" ||
    [[ -s "${local_dir}/err" ]]; then
    say "${name}" FAILED "${n_src}" "unreadable: $(head -n 1 "${local_dir}/err")"
    return 0
  fi
  if ! tar -czf "${archive}/${name}.tar.gz" -C "${tmp}" "${name}" 2> "${local_dir}/err"; then
    say "${name}" FAILED "${n_src}" "tar: $(head -n 1 "${local_dir}/err")"
    rm -f "${archive}/${name}.tar.gz"
    return 0
  fi
  tar -tzf "${archive}/${name}.tar.gz" > "${archive}/${name}.contents.txt"
  n_tar="$(wc -l < "${archive}/${name}.contents.txt")"
  if [[ "${n_tar}" != "${n_src}" ]]; then
    say "${name}" FAILED "${n_src}" "entries: tar ${n_tar}, source ${n_src}"
    return 0
  fi
  rm -rf "${local_dir:?}/x"
  mkdir -p "${local_dir}/x"
  if ! tar -xzf "${archive}/${name}.tar.gz" -C "${local_dir}/x" 2> "${local_dir}/err"; then
    say "${name}" FAILED "${n_src}" "extract: $(head -n 1 "${local_dir}/err")"
    return 0
  fi
  if ! (cd "${local_dir}/x" && sha256sum -c --quiet "${archive}/${name}.sha256") \
    > "${local_dir}/err" 2>&1; then
    say "${name}" FAILED "${n_src}" "checksum: $(head -n 1 "${local_dir}/err")"
    return 0
  fi
  chmod -R u+rwX "${src}" 2> /dev/null || true
  if rm -rf "${src:?}"; then
    say "${name}" packed "${n_src}" "$(du -h "${archive}/${name}.tar.gz" | cut -f1)"
  else
    say "${name}" FAILED "${n_src}" "verified, but the source was not fully removed"
  fi
}

while IFS=$'\t' read -r name _ proposal _; do
  [[ "${proposal}" == "pack" && -n "${name}" && "${name}" != */* ]] || continue
  pack_one "${name}"
done < <(tail -n +2 "${list}")
count() {
  awk -F'\t' -v r="$1" '$2 == r { n++ } END { print n + 0 }' "${status}"
}
echo "tmp-pack: $(count packed) packed, $(count FAILED) failed, $(count skipped) skipped; tars: ${archive}"
