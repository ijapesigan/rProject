#!/usr/bin/env bash
# the variables come from rp-common.sh, which CI's ShellCheck does not follow
# shellcheck disable=SC1091,SC2154
# The monthly check: Conform() over every typed project (conform-all.R),
# read-only, with rProject from its own .library. Writes the rows to
# <work>/tmp/conform/YYYY-MM-DD.tsv and prints only the rows that are new or
# gone since the last run. A row the user accepts goes to
# .setup/ai/conform-exceptions.tsv (project, rule, file, reason; `*` matches
# any value) and is not reported again. It proposes: each project's fixes go in
# that project's next change set.
# Usage: bash .verify/.setup/scripts/rp conform-all
#   IMAGE     default ~/work/sif/docs.sif
#   CORES     projects checked at the same time (default 4)
#   RP_TODAY  the date of the run (default today; for the tests)
set -Eeuo pipefail

# shellcheck source=rp-common.sh
source "$(dirname "${BASH_SOURCE[0]}")/rp-common.sh"

stop() {
  echo "rp conform-all: $*" >&2
  exit 1
}

image="${IMAGE:-${HOME}/work/sif/docs.sif}"
cores="${CORES:-4}"
today="${RP_TODAY:-$(date +%F)}"
out_dir="${work}/tmp/conform"
out="${out_dir}/${today}.tsv"
exceptions="${root}/.setup/ai/conform-exceptions.tsv"
[[ -f "${image}" ]] || stop "no image ${image}"
[[ "${cores}" =~ ^[1-9][0-9]*$ ]] || stop "CORES is not a number: ${cores}"
[[ -d "${root}/.library/rProject" ]] ||
  stop "no rProject in ${root}/.library (make install in rProject)"
mkdir -p "${out_dir}"

# the last run before this one (a second run on a day replaces that day's)
last=""
for f in "${out_dir}"/[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9].tsv; do
  [[ -f "${f}" && "${f}" != "${out}" ]] || continue
  last="${f}"
done

binds=(-B "${HOME}/work:$(readlink -f "${HOME}/work")")
if [[ -d /scratch/ibp5092 ]]; then
  binds+=(-B /scratch/ibp5092)
fi
raw="$(mktemp)"
kept="$(mktemp)"
trap 'rm -f "${raw:?}" "${kept:?}"' EXIT
apptainer exec "${binds[@]}" "${image}" Rscript \
  "${src}/.setup/scripts/conform-all.R" "${work}" "${raw}" "${cores}" \
  "${root}/.library" > "${out_dir}/${today}.log" 2>&1 ||
  stop "Conform() failed: ${out_dir}/${today}.log"
version="$(sed -n 's/^rProject //p' "${out_dir}/${today}.log" | tail -n 1)"
projects="$(sed -n 's/^projects //p' "${out_dir}/${today}.log" | tail -n 1)"

# without the accepted rows
if [[ -f "${exceptions}" ]]; then
  awk -F '\t' '
    FNR == NR {
      if (FNR > 1 && $1 != "") {
        n++; p[n] = $1; r[n] = $2; f[n] = $3
      }
      next
    }
    {
      for (i = 1; i <= n; i++) {
        if ((p[i] == "*" || p[i] == $1) && (r[i] == "*" || r[i] == $3) &&
          (f[i] == "*" || f[i] == $4)) {
          next
        }
      }
      print
    }
  ' "${exceptions}" "${raw}" > "${kept}"
else
  cp "${raw}" "${kept}"
fi
LC_ALL=C sort -u "${kept}" > "${out}"
excepted=$(($(wc -l < "${raw}") - $(wc -l < "${out}")))

count() {
  awk -F '\t' -v class="$1" '$2 == class { n++ } END { print n + 0 }' "${out}"
}
summary="rp conform-all: rProject ${version:-?}, ${projects:-?} projects,"
summary="${summary} $(count fix) fix, $(count decide) decide,"
summary="${summary} $(count error) errors, ${excepted} excepted"
if [[ -z "${last}" ]]; then
  echo "${summary}; first run: ${out}"
  exit 0
fi
changes="${out_dir}/${today}-changes.txt"
{
  LC_ALL=C comm -13 "${last}" "${out}" | sed 's/^/+ /'
  LC_ALL=C comm -23 "${last}" "${out}" | sed 's/^/- /'
} > "${changes}"
head -n 40 "${changes}"
total="$(wc -l < "${changes}")"
[[ "${total}" -le 40 ]] || echo "... $((total - 40)) more lines: ${changes}"
since="$(basename "${last}" .tsv)"
echo "${summary}; new $(grep -c '^+ ' "${changes}" || true)," \
  "gone $(grep -c '^- ' "${changes}" || true) since ${since}: ${out}"
