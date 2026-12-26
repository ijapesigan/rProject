#!/usr/bin/env bash
# the variables come from rp-common.sh, which CI's ShellCheck does not follow
# shellcheck disable=SC1091,SC2154
# rp pack: pack the old change-set logs and the closed specs of the project
# into one compressed archive per month (spec 2026-12-25-pack-records), so
# that the private repository stays small enough for Overleaf's GitHub sync.
# Usage, in the project: bash ../rProject/.verify/.setup/scripts/rp pack
#     [--dry-run] [--days N]
#   (in rProject: bash .verify/.setup/scripts/rp pack)
#   rp pack --show <file>  print one file, packed or not, to stdout
#     (rp unpack <file> is the same); <file> is a name, or
#     .setup/logs/<name>, .setup/ai/specs/<name> (logs/<name>, specs/<name>)
# What is packed: a file of .setup/logs/ or .setup/ai/specs/ whose name starts
# with a date (YYYY-MM-DD-) before the cut-off (today - N days; N is 14, or
# RP_PACK_DAYS), that .verify tracks, and that is the same, byte for byte, as
# the copy in .verify (sent and verified: nothing unsent is packed, and
# Verify() has scanned its content). And:
#   a log: no "(pending)" row (in its "Pushes" table or in index.md), no TODO;
#   a spec: line 3 says "Status: done", "dropped", or "shelved".
# Never: index.md, plan.md, a file without a date, a file of another folder.
# Where: <folder>/archive/YYYY-MM.tar.gz (the month of the name; the members
# are the bare file names) and <folder>/archive/index.tsv (file, month,
# sha256, bytes; a spec also has its status), sorted: grep finds a packed
# file. An archive is rebuilt with sorted members and fixed times, owners,
# and modes (gzip -n): the same files give the same bytes. A month that
# exists is unpacked in a temporary folder (TMPDIR), the new files are added,
# and every member of the new archive is checked against index.tsv before a
# plain file is removed. A file that is in an archive with other content is
# never replaced: the command stops and names it, before it changes anything
# (exit 3; a record that is written again gets a new date, not the old name).
# Prints one line; the details: <work>/tmp/YYYY-MM-DD-pack-<project>.log.
# RP_TODAY replaces today's date (tests). No R, no image: host only.
# The send is the session's: make log TOPIC=<topic> UPDATE=TRUE lists the
# removed files under "Delete" and the archives under "New" or "Edited".
set -Eeuo pipefail

# shellcheck source=rp-common.sh
source "$(dirname "${BASH_SOURCE[0]}")/rp-common.sh"

stop() {
  echo "rp pack: $*" >&2
  exit 1
}
usage() {
  echo "usage: rp pack [--dry-run] [--days N] | rp pack --show <file>" >&2
  exit 2
}

days="${RP_PACK_DAYS:-14}"
dry=0
show=""
while [[ $# -gt 0 ]]; do
  case "$1" in
    --dry-run) dry=1 ;;
    --days)
      [[ $# -ge 2 ]] || usage
      days="$2"
      shift
      ;;
    --show)
      [[ $# -eq 2 ]] || usage
      show="$2"
      shift
      ;;
    *) usage ;;
  esac
  shift
done
[[ "${days}" =~ ^[0-9]+$ ]] || usage

folders=(.setup/logs .setup/ai/specs)
dated='^[0-9]{4}-[0-9]{2}-[0-9]{2}-'

# the row of a file in the index of a folder ("" when it is not packed)
index_row() {
  local index="${project}/$1/archive/index.tsv"
  [[ -f "${index}" ]] || return 0
  awk -F'\t' -v f="$2" 'NR > 1 && $1 == f' "${index}"
}

if [[ -n "${show}" ]]; then
  name="${show##*/}"
  [[ "${name}" =~ ^[A-Za-z0-9][A-Za-z0-9._-]*$ ]] || usage
  where=()
  case "${show}" in
    */*logs/* | logs/*) where=(.setup/logs) ;;
    */*specs/* | specs/*) where=(.setup/ai/specs) ;;
    */*) usage ;;
    *) where=("${folders[@]}") ;;
  esac
  found=()
  for folder in "${where[@]}"; do
    if [[ -f "${project}/${folder}/${name}" || -n "$(index_row "${folder}" "${name}")" ]]; then
      found+=("${folder}")
    fi
  done
  [[ ${#found[@]} -gt 0 ]] || stop "no ${name} in ${where[*]}, plain or packed"
  [[ ${#found[@]} -eq 1 ]] ||
    stop "${name} is a log and a spec: say .setup/logs/${name} or .setup/ai/specs/${name}"
  folder="${found[0]}"
  if [[ -f "${project}/${folder}/${name}" ]]; then
    cat "${project}/${folder}/${name}"
  else
    month="$(index_row "${folder}" "${name}" | cut -f 2)"
    tar -xzOf "${project}/${folder}/archive/${month}.tar.gz" "${name}"
  fi
  exit 0
fi

[[ ${fallback} -eq 0 ]] || stop "no project.R here or above: nothing was packed"
private="${project}/.verify"
[[ -d "${private}/.git" ]] ||
  stop "no .verify in ${project}: bash .setup/scripts/verify.sh, then again"
today="${RP_TODAY:-$(date +%F)}"
cutoff="$(date -d "${today} - ${days} days" +%F)"
mkdir -p "${work}/tmp"
out="${work}/tmp/${today}-pack-$(basename "${project}").log"
tmp="$(mktemp -d)"
trap 'rm -rf "${tmp:?}"' EXIT
{
  echo "[$(date '+%F %T')] ${project}: files dated before ${cutoff}" \
    "$([[ ${dry} -eq 0 ]] || echo "(dry run)")"
} >> "${out}"

sha_of() {
  sha256sum < "$1" | cut -d ' ' -f 1
}

# why a file stays plain ("" when it may be packed)
reason() {
  local folder="$1" name="$2" file="${project}/$1/$2" line
  if ! git -C "${private}" ls-files --error-unmatch -- "${folder}/${name}" \
    > /dev/null 2>&1; then
    echo "not sent (.verify does not track it)"
  elif ! cmp -s "${file}" "${private}/${folder}/${name}"; then
    echo "not sent (differs from .verify)"
  elif [[ "${folder}" == ".setup/logs" ]]; then
    if grep -qE '^\|[[:space:]]*\(pending\)' "${file}" ||
      [[ -n "$(grep -F "| ${name} |" "${project}/.setup/logs/index.md" 2> /dev/null |
        grep -F '(pending)' || true)" ]]; then
      echo "pending push"
    elif grep -q 'TODO' "${file}"; then
      echo "has a TODO"
    fi
  else
    line="$(sed -n '3p' "${file}")"
    if [[ ! "${line}" =~ ^Date:\ [0-9]{4}-[0-9]{2}-[0-9]{2}\.\ Status:\ (done|dropped|shelved)$ ]]; then
      line="${line##*Status: }"
      echo "open or no status (${line:0:40})"
    fi
  fi
}

# the candidates: "<folder> <month> <name>" in ${tmp}/pack, and the counts
: > "${tmp}/pack"
kept=0
for folder in "${folders[@]}"; do
  [[ -d "${project}/${folder}" ]] || continue
  while IFS= read -r name; do
    [[ "${name}" =~ ${dated} && "${name:0:10}" < "${cutoff}" ]] || continue
    why="$(reason "${folder}" "${name}")"
    if [[ -n "${why}" ]]; then
      kept=$((kept + 1))
      echo "keep ${folder}/${name}: ${why}" >> "${out}"
      continue
    fi
    # in an archive already: the same content is only removed here
    row="$(index_row "${folder}" "${name}")"
    if [[ -n "${row}" &&
      "$(cut -f 3 <<< "${row}")" != "$(sha_of "${project}/${folder}/${name}")" ]]; then
      echo "STOPPED: ${folder}/${name} differs from its packed copy" >> "${out}"
      echo "rp pack: ${folder}/${name} is in" \
        "archive/$(cut -f 2 <<< "${row}").tar.gz with other content: nothing" \
        "was packed (rp unpack ${folder}/${name}; give the new one a new name)" >&2
      exit 3
    fi
    printf '%s\t%s\t%s\n' "${folder}" "${name:0:7}" "${name}" >> "${tmp}/pack"
  done < <(find "${project}/${folder}" -maxdepth 1 -type f -printf '%f\n' |
    LC_ALL=C sort)
done

logs="$(awk -F'\t' '$1 == ".setup/logs"' "${tmp}/pack" | wc -l)"
specs="$(awk -F'\t' '$1 == ".setup/ai/specs"' "${tmp}/pack" | wc -l)"
archives="$(cut -f 1,2 "${tmp}/pack" | sort -u | wc -l)"
bytes=0
while IFS=$'\t' read -r folder _ name; do
  bytes=$((bytes + $(wc -c < "${project}/${folder}/${name}")))
done < "${tmp}/pack"
freed="$(awk -v b="${bytes}" 'BEGIN { printf "%.2f", b / 1048576 }')"
summary="${logs} logs, ${specs} specs into ${archives} archives;"
summary+=" ${kept} kept (open or pending); ${freed} MB freed; details: ${out}"

if [[ ${dry} -eq 1 ]]; then
  sed 's/^/would pack /' "${tmp}/pack" | tr '\t' ' ' >> "${out}"
  echo "pack: would pack ${summary}"
  exit 0
fi

# one month of one folder: the old members and the new files, packed again,
# checked, and put in place; then the index; then the plain files go
pack_month() {
  local folder="$1" month="$2" dir="${project}/$1/archive"
  local archive="${dir}/${month}.tar.gz" index="${dir}/index.tsv"
  local stage="${tmp}/stage" check="${tmp}/check" rows="${tmp}/rows"
  local name row status header members listed
  rm -rf "${stage:?}" "${check:?}"
  mkdir -p "${stage}" "${check}" "${dir}"
  header=$'file\tmonth\tsha256\tbytes'
  [[ "${folder}" != ".setup/ai/specs" ]] || header+=$'\tstatus'
  [[ -f "${index}" ]] || printf '%s\n' "${header}" > "${tmp}/index"
  [[ ! -f "${index}" ]] || cp "${index}" "${tmp}/index"
  if [[ -f "${archive}" ]]; then
    tar -xzf "${archive}" -C "${stage}"
  fi
  # the rows of the other months and of this month's old members stay
  awk -F'\t' 'NR > 1' "${tmp}/index" > "${rows}"
  while IFS=$'\t' read -r _ _ name; do
    cp "${project}/${folder}/${name}" "${stage}/${name}"
    [[ -z "$(awk -F'\t' -v f="${name}" '$1 == f' "${rows}")" ]] || continue
    row="${name}"$'\t'"${month}"$'\t'"$(sha_of "${stage}/${name}")"
    row+=$'\t'"$(wc -c < "${stage}/${name}")"
    if [[ "${folder}" == ".setup/ai/specs" ]]; then
      status="$(sed -n '3p' "${stage}/${name}")"
      row+=$'\t'"${status##*Status: }"
    fi
    printf '%s\n' "${row}" >> "${rows}"
  done < <(awk -F'\t' -v d="${folder}" -v m="${month}" '$1 == d && $2 == m' \
    "${tmp}/pack")
  (cd "${stage}" && find . -maxdepth 1 -type f -printf '%f\n' | LC_ALL=C sort) \
    > "${tmp}/members"
  # the same files give the same bytes: the order of the list, no times, no
  # owners, one mode, and no name or time in the gzip header
  tar -C "${stage}" --format=gnu --mtime=@0 --owner=0 --group=0 \
    --numeric-owner --mode=0644 --no-recursion -T "${tmp}/members" -cf - |
    gzip -n -9 > "${tmp}/new.tar.gz"
  # every member of the new archive against the index, and no member more
  tar -xzf "${tmp}/new.tar.gz" -C "${check}"
  while IFS= read -r name; do
    row="$(awk -F'\t' -v f="${name}" -v m="${month}" '$1 == f && $2 == m' "${rows}")"
    [[ -n "${row}" && -f "${check}/${name}" &&
      "$(cut -f 3 <<< "${row}")" == "$(sha_of "${check}/${name}")" ]] ||
      stop "${folder}/archive/${month}.tar.gz: ${name} does not match" \
        "index.tsv; the archive and the plain files are as they were"
  done < "${tmp}/members"
  members="$(wc -l < "${tmp}/members")"
  listed="$(awk -F'\t' -v m="${month}" '$2 == m' "${rows}" | wc -l)"
  [[ "${members}" == "${listed}" ]] ||
    stop "${folder}/archive/${month}.tar.gz and index.tsv differ in their" \
      "members; the archive and the plain files are as they were"
  cp "${tmp}/new.tar.gz" "${archive}.new"
  mv "${archive}.new" "${archive}"
  {
    printf '%s\n' "${header}"
    LC_ALL=C sort -t$'\t' -k1,1 "${rows}"
  } > "${index}.new"
  mv "${index}.new" "${index}"
  cmp -s "${tmp}/new.tar.gz" "${archive}" ||
    stop "${archive} was not written whole; the plain files are as they were"
  while IFS=$'\t' read -r _ _ name; do
    rm -f "${project:?}/${folder}/${name:?}"
    echo "packed ${folder}/${name} -> archive/${month}.tar.gz" >> "${out}"
  done < <(awk -F'\t' -v d="${folder}" -v m="${month}" '$1 == d && $2 == m' \
    "${tmp}/pack")
}

while IFS=$'\t' read -r folder month; do
  pack_month "${folder}" "${month}"
done < <(cut -f 1,2 "${tmp}/pack" | sort -u)
echo "pack: ${summary}"
