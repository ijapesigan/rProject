#!/usr/bin/env bash
# rp-common.sh sets src, root, and work
# shellcheck disable=SC1091,SC2154
# rp tmp-clean: list the folders of <work>/tmp that may be cleaned, and pack
# them (spec 2026-12-23-scratch-files). The file system of the projects limits
# the number of files; <work>/tmp is where most of them collect.
# Usage: bash .verify/.setup/scripts/rp tmp-clean            list (read-only)
#        bash .verify/.setup/scripts/rp tmp-clean pack <list> pack the "pack"
#          rows of a list (after the user's yes): tmp-pack.sh, a Slurm job
#          where sbatch exists (SBATCH_ARGS; the account: slurm.sh;
#          BUILD=host packs here instead)
# A folder is kept when a handoff, an open spec, or a plan names it
# ("tmp/<name>"), when its OWNER file has no date or a date that has not passed
# ("until: YYYY-MM-DD"), or when its name starts with a date of the last
# RP_TMP_DAYS days (default 14). Everything else gets "pack".
# The list: <work>/tmp/YYYY-MM-DD-tmp-clean.tsv (folder, files, proposal, why).
# Prints at most 12 lines. RP_TODAY replaces today's date (tests).
set -Eeuo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=.setup/scripts/rp-common.sh
source "${here}/rp-common.sh"
# shellcheck source=.setup/scripts/slurm.sh
source "${here}/slurm.sh"

today="${RP_TODAY:-$(date +%F)}"
days="${RP_TMP_DAYS:-14}"
tmp="${work}/tmp"
[[ -d "${tmp}" ]] || {
  echo "tmp-clean: no ${tmp}"
  exit 0
}

if [[ "${1:-}" == "pack" ]]; then
  list="${2:-}"
  [[ -f "${list}" ]] || {
    echo "usage: rp tmp-clean pack <list.tsv>" >&2
    exit 2
  }
  pack="${src}/.setup/scripts/tmp-pack.sh"
  out="${tmp}/${today}-tmp-pack"
  if [[ "${BUILD:-}" != "host" ]] && command -v sbatch > /dev/null 2>&1; then
    # the arguments of sbatch are words
    # shellcheck disable=SC2086
    job="$(sbatch --parsable ${SBATCH_ARGS:-} --cpus-per-task=1 \
      --mem=8G --time=12:00:00 --job-name=tmp-pack --output="${out}.out" \
      "${pack}" "${list}" "${out}.tsv")"
    echo "tmp-clean: Slurm job ${job} (account ${SBATCH_ACCOUNT}); status: ${out}.tsv"
  else
    bash "${pack}" "${list}" "${out}.tsv"
  fi
  exit 0
fi
[[ $# -eq 0 ]] || {
  echo "usage: rp tmp-clean [pack <list.tsv>]" >&2
  exit 2
}

cutoff="$(date -d "${today} - ${days} days" +%F)"
names="$(mktemp)"
counts="$(mktemp)"
trap 'rm -f "${names}" "${counts}"' EXIT
# what the handoffs, the open specs, and the plans name
{
  cat "${work}"/*/.setup/ai/handoff.md "${work}"/*/.setup/ai/plan.md 2> /dev/null || true
  for f in "${root}"/.setup/ai/specs/*.md; do
    [[ -f "${f}" ]] || continue
    status="$(sed -n '3p' "${f}")"
    if [[ "${status}" =~ Status:\ (draft|approved|waiting) ]]; then
      cat "${f}"
    fi
  done
} > "${names}"
(cd "${tmp}" && find . -xdev -mindepth 1 2> /dev/null) |
  awk -F/ '{ n[$2]++ } END { for (k in n) print k "\t" n[k] }' > "${counts}"

list="${tmp}/${today}-tmp-clean.tsv"
printf 'folder\tfiles\tproposal\twhy\n' > "${list}"
while IFS=$'\t' read -r name files; do
  [[ -d "${tmp}/${name}" ]] || continue
  proposal="pack"
  why="undated, no OWNER file"
  day="${name:0:10}"
  if [[ "${day}" =~ ^[0-9]{4}-[0-9]{2}-[0-9]{2}$ ]]; then
    why="older than ${days} days, no OWNER file"
    if [[ ! "${day}" < "${cutoff}" ]]; then
      proposal="keep"
      why="of the last ${days} days"
    fi
  fi
  if [[ -f "${tmp}/${name}/OWNER" ]]; then
    until="$(sed -n 's/^until: *\([0-9-]\{10\}\).*/\1/p' "${tmp}/${name}/OWNER" | head -n 1)"
    if [[ -z "${until}" ]]; then
      proposal="keep"
      why="OWNER file, no date"
    elif [[ "${until}" < "${today}" ]]; then
      proposal="pack"
      why="OWNER file: until ${until}"
    else
      proposal="keep"
      why="OWNER file: until ${until}"
    fi
  fi
  if grep -qF -- "tmp/${name}" "${names}"; then
    proposal="keep"
    why="named in a handoff, an open spec, or a plan"
  fi
  printf '%s\t%s\t%s\t%s\n' "${name}" "${files}" "${proposal}" "${why}"
done < <(sort -t$'\t' -k2,2nr "${counts}") >> "${list}"

# the ten largest (no head: a closed pipe would stop the script)
awk -F'\t' 'NR > 1 && $3 == "pack" && ++n <= 10 { printf "  %s  %s (%s)\n", $2, $1, $4 }' \
  "${list}"
awk -F'\t' -v list="${list}" '
  NR > 1 { n++; f += $2; if ($3 == "pack") { p++; pf += $2 } }
  END {
    printf "tmp-clean: %d folders, %d files; pack %d (%d files), keep %d; list: %s\n",
      n, f, p, pf, n - p, list
  }' "${list}"
