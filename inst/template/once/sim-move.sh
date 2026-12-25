#!/usr/bin/env bash
# The mover of a simulation: packs each finished block of cells on the fast
# tier as one .tar.gz with a SHA-256 list of its cells, in the archive.
# Usage: bash sim-move.sh [<output> <archive>]
###############################################################################
# Written once by rProject::Template() (inst/template/once/sim-move.sh), in
# .sim/ of a "man" project; Conform() flags a copy that differs (rule
# sim-move). Plain bash: no R and no image. On Roar it runs as one Slurm job
# after the array (sim-move-job.sh); elsewhere, by hand or from a timer.
#
# Layout:
#   <output>/<study>/block-00001/             cells, markers, DONE
#   <archive>/<project>/<study>/block-00001.tar.gz
#   <archive>/<project>/<study>/block-00001.sha256
#   A block is any folder named block-* under <output>; its path below
#   <output> is kept below <archive>/<project>. The members of the .tar.gz
#   are the names in the list (no folder).
#
# A block is moved when it has the file DONE and no *.marker (a marker is a
# cell that runs or crashed). Its cells are every file in it but DONE and
# tmp-* (a half-written cell). For each such block:
#   1. sha256sum of each cell into the list, before any compression;
#   2. tar -czf of the listed cells, on the node's local disk;
#   3. the .tar.gz and the list are copied to <archive>/.../.incoming/;
#   4. the copy is unpacked and every cell is checked against the list;
#   5. the .tar.gz is renamed into place, then the list (the list is the
#      mark that a block is archived: resume reads the lists, never the
#      .tar.gz files);
#   6. only then is the block folder deleted.
# Any failure leaves the block where it is; the next run tries again. A
# block that is archived already is never written again: its source, when
# still there (a run killed before step 6), is deleted only if its cells
# match the archived list and the archived .tar.gz verifies.
# Nothing is uploaded, and no file is touched to defeat a purge.
#
# Settings (environment variables):
#   SIM_OUTPUT   the fast tier of this project (or the first argument),
#                for example /scratch/$USER/sim-output/<project>
#   SIM_ARCHIVE  the archive of all projects (or the second argument), for
#                example /scratch/$USER/archive/sim. The script stops when
#                one of the two is not set, when they are the same folder,
#                or when one is inside the other
#   SIM_PROJECT  the folder under SIM_ARCHIVE (default: the name of the
#                folder above this script's folder)
#   SIM_TMP      where a block is packed and checked (default: TMPDIR, or
#                /tmp): about twice the size of the largest block
#   SIM_LOG_DIR  where the log goes (default: ~/work/tmp when it exists,
#                else SIM_TMP): <date>-sim-move-<project>.log
#   SIM_COPY     the command that copies one file (default: cp)
#
# Output: one line,
#   sim-move: <project>: <n> moved, <n> already archived, <n> not done,
#   <n> with a marker, <n> failed; log: <file>
# and exit status 1 when a block failed or the run stopped.
###############################################################################

set -Eeuo pipefail

Stop() {
  echo "sim-move: STOPPED: $*"
  exit 1
}

output="${1:-${SIM_OUTPUT:-}}"
archive="${2:-${SIM_ARCHIVE:-}}"
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
project="${SIM_PROJECT:-$(basename "$(dirname "${here}")")}"
copy="${SIM_COPY:-cp}"

[[ -n "${output}" ]] || Stop "SIM_OUTPUT is not set"
[[ -n "${archive}" ]] || Stop "SIM_ARCHIVE is not set"
[[ -d "${output}" ]] || Stop "no folder ${output} (SIM_OUTPUT)"
[[ -n "${project}" && "${project}" != */* && "${project}" != .* ]] ||
  Stop "'${project}' is not a project name (SIM_PROJECT)"
output="$(readlink -f "${output}")"
# the archive may not exist yet: it is made after the checks
archive="$(readlink -m "${archive}")"
[[ "${output}" != "${archive}" ]] ||
  Stop "SIM_OUTPUT and SIM_ARCHIVE are the same folder (${output})"
[[ "${output}/" != "${archive}/"* && "${archive}/" != "${output}/"* ]] ||
  Stop "SIM_OUTPUT and SIM_ARCHIVE are inside each other"
root="${archive}/${project}"
mkdir -p "${root}" || Stop "cannot make ${root} (SIM_ARCHIVE)"

tmp="${SIM_TMP:-${TMPDIR:-/tmp}}"
[[ -d "${tmp}" ]] || Stop "no folder ${tmp} (SIM_TMP)"
tmp="$(readlink -f "${tmp}")"
log_dir="${SIM_LOG_DIR:-${HOME}/work/tmp}"
[[ -d "${log_dir}" ]] || log_dir="${tmp}"
log="${log_dir}/$(date +%F)-sim-move-${project}.log"

# one run at a time for a project
exec 9> "${root}/.sim-move.lock"
flock -n 9 || Stop "another sim-move runs for ${project} (${root})"

work="$(mktemp -d "${tmp}/sim-move-XXXXXX")"
trap 'rm -rf "${work:?}"' EXIT
trap 'exit 143' HUP INT TERM

Log() {
  echo "$(date '+%F %T') $*" >> "${log}"
}

# the .tar.gz holds exactly the cells of the list, each with its checksum
Verify() {
  local tar="$1" list="$2" check="${work}/check" status=0
  rm -rf "${check:?}"
  mkdir "${check}" || return 1
  tar -xzf "${tar}" -C "${check}" >> "${log}" 2>&1 || status=1
  if [[ "${status}" -eq 0 ]]; then
    (cd "${check}" && sha256sum --quiet --strict -c "${list}") \
      >> "${log}" 2>&1 || status=1
  fi
  [[ "$(find "${check}" -mindepth 1 | wc -l)" == "$(wc -l < "${list}")" ]] ||
    status=1
  rm -rf "${check:?}"
  return "${status}"
}

# the source goes last, and only a finished block below the output folder
Remove() {
  local block="$1"
  [[ -n "${block}" && "${block}" == "${output}/"* &&
    "$(basename "${block}")" == block-* && -f "${block}/DONE" ]] ||
    return 1
  rm -rf "${block:?}" || return 1
  # an empty study folder goes too; one that is not empty stays
  if [[ "$(dirname "${block}")" != "${output}" ]]; then
    rmdir "$(dirname "${block}")" 2> /dev/null || true
  fi
}

# exit status: 0 moved, 10 not done, 11 a marker, 12 already archived;
# anything else is a failure, and the block stays
Move() {
  local block="$1" rel name target incoming other
  rel="${block#"${output}"/}"
  name="$(basename "${block}")"
  target="${root}/$(dirname "${rel}")"
  target="${target%/.}"
  incoming="${target}/.incoming"
  [[ -f "${block}/DONE" ]] || exit 10
  if compgen -G "${block}/*.marker" > /dev/null; then
    Log "left: ${rel}: a marker"
    exit 11
  fi
  other="$(find "${block}" -mindepth 1 ! -type f -print -quit)"
  if [[ -n "${other}" ]]; then
    Log "FAILED: ${rel}: not a file: ${other}"
    exit 1
  fi
  find "${block}" -mindepth 1 -maxdepth 1 -type f ! -name DONE \
    ! -name 'tmp-*' -printf '%f\n' | LC_ALL=C sort > "${work}/names"
  if [[ ! -s "${work}/names" ]]; then
    Log "FAILED: ${rel}: DONE, and no cell"
    exit 1
  fi
  Log "start: ${rel}: $(wc -l < "${work}/names") cells"
  (cd "${block}" && xargs -d '\n' -a "${work}/names" sha256sum --) \
    > "${work}/${name}.sha256"
  if [[ -e "${target}/${name}.sha256" ]]; then
    # archived by a run that was killed before it deleted the source
    if cmp -s "${work}/${name}.sha256" "${target}/${name}.sha256" &&
      [[ -f "${target}/${name}.tar.gz" ]] &&
      Verify "${target}/${name}.tar.gz" "${target}/${name}.sha256" &&
      Remove "${block}"; then
      Log "already archived: ${rel}: the source is deleted"
      exit 12
    fi
    Log "FAILED: ${rel}: differs from the archived block; both are kept"
    exit 1
  fi
  tar -czf "${work}/${name}.tar.gz" -C "${block}" -T "${work}/names"
  mkdir -p "${incoming}"
  rm -f "${incoming:?}/${name}.tar.gz" "${incoming:?}/${name}.sha256"
  "${copy}" "${work}/${name}.tar.gz" "${incoming}/${name}.tar.gz"
  "${copy}" "${work}/${name}.sha256" "${incoming}/${name}.sha256"
  sync "${incoming}/${name}.tar.gz" "${incoming}/${name}.sha256"
  cmp "${work}/${name}.sha256" "${incoming}/${name}.sha256" >> "${log}" 2>&1
  Verify "${incoming}/${name}.tar.gz" "${work}/${name}.sha256"
  # a .tar.gz without its list is a half move: it is written again
  mv -f "${incoming}/${name}.tar.gz" "${target}/${name}.tar.gz"
  mv "${incoming}/${name}.sha256" "${target}/${name}.sha256"
  rmdir "${incoming}" 2> /dev/null || true
  Remove "${block}"
  Log "moved: ${rel}"
}

moved=0
archived=0
waiting=0
marker=0
failed=0
mapfile -d '' blocks < <(
  find "${output}" -type d -name 'block-*' -print0 | LC_ALL=C sort -z
)
for block in "${blocks[@]}"; do
  status=0
  # a subshell that is not a condition: any failed command ends the block
  set +e
  (
    set -e
    Move "${block}"
  ) 2>> "${log}"
  status=$?
  set -e
  rm -rf "${work:?}/check"
  rm -f "${work:?}"/names "${work:?}"/*.tar.gz "${work:?}"/*.sha256
  case "${status}" in
    0) moved=$((moved + 1)) ;;
    10) waiting=$((waiting + 1)) ;;
    11) marker=$((marker + 1)) ;;
    12) archived=$((archived + 1)) ;;
    *)
      failed=$((failed + 1))
      Log "FAILED: ${block#"${output}"/}: left where it is (${status})"
      ;;
  esac
done

echo "sim-move: ${project}: ${moved} moved, ${archived} already archived," \
  "${waiting} not done, ${marker} with a marker, ${failed} failed;" \
  "log: ${log}"
[[ "${failed}" -eq 0 ]]
