#!/usr/bin/env bash
# Splits the packed blocks of a simulation that are over the size limit of
# an upload into parts with checksums, and joins the parts after a download.
# Usage: bash sim-split.sh split <file or folder>
#        bash sim-split.sh join <name>.parts.sha256 or <folder>
###############################################################################
# Written once by rProject::Template() (inst/template/once/sim-split.sh), in
# .sim/ of a "man" project; Conform() flags a copy that differs (rule
# sim-move). Plain bash: no R and no image. It runs before an upload and
# after a download, on any machine, and is not part of the mover: a block is
# one .tar.gz of any size in the archive, and only an upload has a limit
# (a release asset stops at 2 GB).
#
# split: each *.tar.gz over the limit (the file, or every one below the
#   folder) is cut into <name>.part-000, <name>.part-001, ... next to it,
#   and <name>.parts.sha256 lists the checksum of each part and, in its last
#   line, of the whole file. A file at or under the limit is left as it is.
#   A file whose parts are there and verify is not split again.
# join: each part is checked against <name>.parts.sha256, the parts are
#   joined under a temporary name, the whole file is checked, and it is
#   renamed to <name> next to the parts. A wrong or missing part stops the
#   join of that file, and a file that is there and differs is not replaced.
# Neither mode deletes a file: remove the parts (after a join) or the whole
# file (after an upload) yourself.
#
# Settings (environment variables):
#   SIM_SPLIT_BYTES  the limit and the size of a part, in bytes (default:
#                    2000000000, under the 2 GB of a release asset)
#
# Output: one line,
#   sim-split: split: <n> files, <n> split (<n> parts), <n> already split,
#   <n> failed
#   sim-split: join: <n> joined, <n> already joined, <n> failed
# and exit status 1 when a file failed.
###############################################################################

set -Eeuo pipefail

Stop() {
  echo "sim-split: STOPPED: $*"
  exit 1
}

mode="${1:-}"
target="${2:-}"
limit="${SIM_SPLIT_BYTES:-2000000000}"
[[ "${mode}" == "split" || "${mode}" == "join" ]] ||
  Stop "usage: sim-split.sh split|join <file or folder>"
[[ -e "${target}" ]] || Stop "no file or folder '${target}'"
[[ "${limit}" =~ ^[1-9][0-9]*$ ]] ||
  Stop "SIM_SPLIT_BYTES is not a number of bytes (${limit})"

Sum() {
  sha256sum < "$1" | awk '{ print $1 }'
}

# exit status: 0 split, 10 at or under the limit, 12 already split
Split() {
  local file="$1" dir name list joined
  dir="$(dirname "${file}")"
  name="$(basename "${file}")"
  list="${dir}/${name}.parts.sha256"
  [[ "$(stat -c %s "${file}")" -gt "${limit}" ]] || exit 10
  cd "${dir}"
  if [[ -f "${list}" ]] && sha256sum --quiet --strict -c "${list}" \
    > /dev/null 2>&1; then
    exit 12
  fi
  split -b "${limit}" -d -a 3 "${name}" "${name}.part-"
  # the list is written last, under a temporary name: it marks a finished
  # split
  {
    sha256sum -- "${name}".part-[0-9][0-9][0-9]
    sha256sum -- "${name}"
  } > "${list}.tmp"
  # the parts, joined, are the file
  joined="$(cat "${name}".part-[0-9][0-9][0-9] | sha256sum)"
  [[ "${joined%% *}" == "$(Sum "${name}")" ]]
  mv "${list}.tmp" "${list}"
}

# exit status: 0 joined, 12 already joined
Join() {
  local list="$1" dir name whole
  dir="$(dirname "${list}")"
  name="$(basename "${list}" .parts.sha256)"
  cd "${dir}"
  whole="$(awk -v name="${name}" '$2 == name { print $1 }' "${list}")"
  [[ "${whole}" =~ ^[0-9a-f]{64}$ ]]
  if [[ -e "${name}" ]]; then
    # never replaced: the same file is done, another one is a failure
    [[ "$(Sum "${name}")" == "${whole}" ]]
    exit 12
  fi
  awk -v name="${name}" \
    'index($2, name ".part-") == 1 && length($2) == length(name) + 9' \
    "${list}" > "${name}.joining.list"
  [[ -s "${name}.joining.list" ]]
  sha256sum --quiet --strict -c "${name}.joining.list" >&2
  awk '{ print $2 }' "${name}.joining.list" | LC_ALL=C sort |
    xargs -d '\n' cat -- > "${name}.joining"
  [[ "$(Sum "${name}.joining")" == "${whole}" ]]
  mv "${name}.joining" "${name}"
}

if [[ "${mode}" == "split" ]]; then
  pattern='*.tar.gz'
else
  pattern='*.parts.sha256'
fi
if [[ -d "${target}" ]]; then
  mapfile -d '' files < <(
    find "${target}" -type f -name "${pattern}" -print0 | LC_ALL=C sort -z
  )
else
  files=("${target}")
fi

done_n=0
parts=0
same=0
already=0
failed=0
for file in "${files[@]}"; do
  file="$(readlink -f "${file}")"
  status=0
  # a subshell that is not a condition: any failed command ends the file
  set +e
  (
    set -e
    if [[ "${mode}" == "split" ]]; then
      Split "${file}"
    else
      Join "${file}"
    fi
  )
  status=$?
  set -e
  case "${status}" in
    0)
      done_n=$((done_n + 1))
      if [[ "${mode}" == "split" ]]; then
        parts=$((parts + $(grep -c '\.part-[0-9]*$' "${file}.parts.sha256")))
      fi
      ;;
    10) same=$((same + 1)) ;;
    12) already=$((already + 1)) ;;
    *)
      failed=$((failed + 1))
      echo "sim-split: FAILED: ${file}" >&2
      # the half-written files of this run only; no part is deleted
      rm -f "${file}.parts.sha256.tmp" \
        "${file%.parts.sha256}.joining" "${file%.parts.sha256}.joining.list"
      ;;
  esac
  if [[ "${mode}" == "join" ]]; then
    rm -f "${file%.parts.sha256}.joining.list"
  fi
done

if [[ "${mode}" == "split" ]]; then
  echo "sim-split: split: ${#files[@]} files, ${done_n} split" \
    "(${parts} parts), ${already} already split, ${failed} failed"
else
  echo "sim-split: join: ${done_n} joined, ${already} already joined," \
    "${failed} failed"
fi
[[ "${failed}" -eq 0 ]]
