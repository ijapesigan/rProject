#!/usr/bin/env bash
# rp-common.sh sets src, root, and work
# shellcheck disable=SC1091,SC2154
# rp data: a project's large files as release assets of its private data
# repository (spec 2026-12-25-rp-data). The repository is
# jeksterslab-psu/<project>-data (.setup/repo/private-data.md); the tracked
# manifest .setup/repo/data.tsv says where each file lives (path, release,
# asset, bytes, sha256, date). make never uploads or downloads; make log
# leaves the manifest's paths out of a send.
# Usage: bash .verify/.setup/scripts/rp data put <project> <path> ...
#        bash .verify/.setup/scripts/rp data get <project> [<path> ...]
#        bash .verify/.setup/scripts/rp data status <project>
#        bash .verify/.setup/scripts/rp data pack <project> <study> <label>
#        bash .verify/.setup/scripts/rp data unpack <project> <study> <label>
#   put     upload the files (paths in the project) as one new release
#           (YYYY-MM-DD-<n>) and write their rows. A file whose SHA-256 is
#           its row's is not uploaded again. The repository is created,
#           private, when it does not exist. Only on the author's word: it
#           sends files to GitHub. It refuses a file of 2 GB or more (the
#           limit of an asset: compress or split it), a path in
#           .setup/data-private/ (restricted data), a file the private
#           repository tracks, and a path outside the project.
#   get     download the listed files that are missing here (all rows, or
#           the paths given) and check each SHA-256. A local file that
#           differs from its row is named and not overwritten.
#   status  each row as present, missing, or differs, and the files over
#           50 MB that are in neither the private repository nor the
#           manifest. No network; REMOTE=1 also checks that each asset exists.
#   pack    one run of a simulation as two files to put: the folder
#           .sim/output/<study>/ as .sim/output/<study>-<label>.tar.gz, with
#           the SHA-256 of each file in <study>-<label>.sha256 (<label>: the
#           version or commit of the package). The tar is unpacked and checked
#           first. Nothing is uploaded, removed, or overwritten. It refuses a
#           folder with a link or a file named like a secret.
#   unpack  the folder back from the two files, after each SHA-256 is checked;
#           refused when .sim/output/<study>/ holds files
#   --dry-run (put, get, pack)  say what would be done, and do nothing
# An asset is named by the file's path: each "/" becomes "__", a leading dot
# "dot-", and any other character outside A-Za-z0-9._- becomes "_".
# The manifest goes out with the project's next send.
set -Eeuo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=.setup/scripts/rp-common.sh
source "${here}/rp-common.sh"

stop() {
  echo "data: $*" >&2
  exit 1
}
usage() {
  echo "usage: rp data put|get|status <project> [--dry-run] [<path> ...]" >&2
  echo "       rp data pack|unpack <project> <study> <label>" >&2
  exit 2
}

verb="${1:-}"
name="${2:-}"
[[ $# -ge 2 && "${verb}" =~ ^(put|get|status|pack|unpack)$ ]] || usage
shift 2
dry=0
paths=()
for arg in "$@"; do
  if [[ "${arg}" == "--dry-run" ]]; then
    dry=1
  else
    paths+=("${arg}")
  fi
done
name="${name%/}"
dir="${work}/${name}"
[[ -d "${dir}/.setup" && "${name}" != */* ]] || stop "no project ${dir}"
dir="$(cd "${dir}" && pwd -P)"
manifest="${dir}/.setup/repo/data.tsv"
repo_file="${dir}/.setup/repo/private-data.md"
header=$'path\trelease\tasset\tbytes\tsha256\tdate'
limit=2147483648
today="${RP_TODAY:-$(date +%F)}"

# the data repository: private-data.md, else <owner>/<project>-data, with
# the owner of the private repository
repo=""
if [[ -f "${repo_file}" ]]; then
  repo="$(head -n 1 "${repo_file}" | tr -d '[:space:]')"
fi
if [[ "${verb}" != *pack && (-z "${repo}" || "${repo}" == "none") ]]; then
  owner="$(head -n 1 "${dir}/.setup/repo/private-github.md" 2> /dev/null |
    tr -d '[:space:]' || true)"
  owner="${owner%%/*}"
  default="${owner:-jeksterslab-psu}/${name}-data"
  if [[ "${verb}" != "put" ]]; then
    echo "data ${verb}: ${name} has no data repository" \
      "(.setup/repo/private-data.md); nothing to do"
    exit 0
  fi
  repo="${default}"
fi
[[ "${verb}" == *pack || "${repo}" =~ ^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$ ]] ||
  stop "not an OWNER/REPO in ${repo_file}: ${repo}"

# a path as the manifest has it: relative to the project, no ./ and no ..
relative() {
  local full
  full="$(cd "${dir}" && readlink -m -- "$1")"
  [[ "${full}" == "${dir}/"* ]] || stop "outside the project: $1"
  echo "${full#"${dir}/"}"
}
asset_name() {
  local a="${1//\//__}"
  [[ "${a}" != .* ]] || a="dot-${a#.}"
  echo "${a//[^A-Za-z0-9._-]/_}"
}
sha() {
  sha256sum < "$1" | awk '{ print $1 }'
}
# a field of a path's row (2 release, 3 asset, 4 bytes, 5 sha256)
row() {
  [[ -f "${manifest}" ]] || return 0
  awk -F '\t' -v p="$1" -v n="$2" 'NR > 1 && $1 == p { print $n }' \
    "${manifest}" | tail -n 1
}
rows() {
  [[ -f "${manifest}" ]] || return 0
  awk -F '\t' 'NR > 1 && $1 != "" { print $1 }' "${manifest}"
}
tracked() {
  [[ -d "${dir}/.verify/.git" ]] &&
    git -C "${dir}/.verify" ls-files --error-unmatch -- "$1" > /dev/null 2>&1
}

put() {
  local p rel size sum asset tag n new=() skipped=0 total=0 line
  local staged="${scratch}"
  [[ ${#paths[@]} -gt 0 ]] || usage
  : > "${staged}/rows"
  for p in "${paths[@]}"; do
    rel="$(relative "${p}")"
    [[ -f "${dir}/${rel}" ]] || stop "no file ${rel}"
    [[ "${rel}" != .setup/data-private/* ]] ||
      stop "${rel} is restricted data (.setup/data-private/): not uploaded"
    ! tracked "${rel}" ||
      stop "${rel} is in the private repository: it needs no data release"
    size="$(stat -c %s "${dir}/${rel}")"
    [[ "${size}" -lt "${limit}" ]] ||
      stop "${rel} is ${size} bytes; an asset is under 2 GB: compress or split it"
    sum="$(sha "${dir}/${rel}")"
    if [[ "$(row "${rel}" 5)" == "${sum}" ]]; then
      skipped=$((skipped + 1))
      continue
    fi
    asset="$(asset_name "${rel}")"
    [[ ! -e "${staged}/${asset}" ]] ||
      stop "two files would be the asset ${asset}: put them one at a time"
    ln -s "${dir}/${rel}" "${staged}/${asset}"
    printf '%s\t%s\t%s\t%s\n' "${rel}" "${asset}" "${size}" "${sum}" \
      >> "${staged}/rows"
    new+=("${staged}/${asset}")
    total=$((total + size))
  done
  if [[ ${#new[@]} -eq 0 ]]; then
    echo "data put: 0 files (${skipped} unchanged since their release)"
    return 0
  fi
  if [[ ${dry} -eq 1 ]]; then
    cut -f 1,3 "${staged}/rows" | sed 's/^/data put (dry run): /'
    echo "data put (dry run): ${#new[@]} files, ${total} bytes, to ${repo};" \
      "${skipped} unchanged"
    return 0
  fi
  if ! gh repo view "${repo}" > /dev/null 2>&1; then
    echo "data put: creating the private repository ${repo}"
    gh repo create "${repo}" --private --add-readme \
      --description "Large files of ${name} (release assets; see its data.tsv)" \
      > /dev/null || stop "could not create ${repo}"
  fi
  # recorded before the upload: after a failed one, get says what is missing
  echo "${repo}" > "${repo_file}"
  n=1
  while gh release view "${today}-${n}" --repo "${repo}" > /dev/null 2>&1; do
    n=$((n + 1))
  done
  tag="${today}-${n}"
  gh release create "${tag}" --repo "${repo}" --title "${tag}" \
    --notes "rp data put: ${#new[@]} files of ${name}" "${new[@]}" > /dev/null ||
    stop "the upload to ${repo} failed (release ${tag}); nothing was recorded"
  # what GitHub holds: every asset, with its size
  gh release view "${tag}" --repo "${repo}" --json assets \
    --jq '.assets[] | "\(.name)\t\(.size)"' > "${staged}/held"
  while IFS=$'\t' read -r rel asset size sum; do
    grep -qxF "${asset}"$'\t'"${size}" "${staged}/held" ||
      stop "release ${tag} does not hold ${asset} (${size} bytes);" \
        "nothing was recorded"
  done < "${staged}/rows"
  # the rows: a file's old row is replaced
  [[ -f "${manifest}" ]] || echo "${header}" > "${manifest}"
  {
    echo "${header}"
    {
      awk -F '\t' 'NR == FNR { new[$1] = 1; next }
        FNR > 1 && !($1 in new)' "${staged}/rows" "${manifest}"
      while IFS=$'\t' read -r rel asset size sum; do
        printf '%s\t%s\t%s\t%s\t%s\t%s\n' "${rel}" "${tag}" "${asset}" \
          "${size}" "${sum}" "${today}"
      done < "${staged}/rows"
    } | LC_ALL=C sort -t $'\t' -k 1,1
  } > "${staged}/manifest"
  cp "${staged}/manifest" "${manifest}"
  line="data put: ${#new[@]} files, ${total} bytes; release ${tag} of ${repo}"
  [[ ${skipped} -eq 0 ]] || line="${line}; ${skipped} unchanged"
  echo "${line} (send .setup/repo/data.tsv and private-data.md)"
}

get() {
  local rel list=() fetched=0 present=0 differ=0 failed=0 tag asset
  local tmp="${scratch}"
  [[ -f "${manifest}" ]] ||
    stop "${repo} is recorded, but no upload was (no .setup/repo/data.tsv)"
  if [[ ${#paths[@]} -gt 0 ]]; then
    for rel in "${paths[@]}"; do
      rel="$(relative "${rel}")"
      [[ -n "$(row "${rel}" 5)" ]] || stop "${rel} is not in the manifest"
      list+=("${rel}")
    done
  else
    mapfile -t list < <(rows)
  fi
  for rel in "${list[@]}"; do
    if [[ -f "${dir}/${rel}" ]]; then
      if [[ "$(sha "${dir}/${rel}")" == "$(row "${rel}" 5)" ]]; then
        present=$((present + 1))
      else
        differ=$((differ + 1))
        echo "data get: ${rel} differs from its row (kept as it is)"
      fi
      continue
    fi
    tag="$(row "${rel}" 2)"
    asset="$(row "${rel}" 3)"
    if [[ ${dry} -eq 1 ]]; then
      echo "data get (dry run): ${rel} from ${tag}"
      fetched=$((fetched + 1))
      continue
    fi
    rm -rf "${tmp:?}/one"
    mkdir -p "${tmp}/one"
    if ! gh release download "${tag}" --repo "${repo}" --pattern "${asset}" \
      --dir "${tmp}/one" > /dev/null 2>&1 || [[ ! -f "${tmp}/one/${asset}" ]]; then
      failed=$((failed + 1))
      echo "data get: ${rel}: no asset ${asset} in release ${tag} of ${repo}"
      continue
    fi
    if [[ "$(sha "${tmp}/one/${asset}")" != "$(row "${rel}" 5)" ]]; then
      failed=$((failed + 1))
      echo "data get: ${rel}: the download does not match its SHA-256 (not kept)"
      continue
    fi
    mkdir -p "$(dirname "${dir}/${rel}")"
    mv "${tmp}/one/${asset}" "${dir}/${rel}"
    fetched=$((fetched + 1))
  done
  echo "data get: ${fetched} fetched, ${present} present, ${differ} differ," \
    "${failed} failed (${repo})"
  [[ ${failed} -eq 0 ]]
}

status() {
  local rel present=0 missing=0 differ=0 gone=0 large=0 f held
  while IFS= read -r rel; do
    if [[ ! -f "${dir}/${rel}" ]]; then
      missing=$((missing + 1))
      echo "data status: missing here: ${rel}"
    elif [[ "$(sha "${dir}/${rel}")" != "$(row "${rel}" 5)" ]]; then
      differ=$((differ + 1))
      echo "data status: differs from its row: ${rel}"
    else
      present=$((present + 1))
    fi
    if [[ "${REMOTE:-0}" == "1" ]]; then
      # read all names first: grep -q would close the pipe on gh
      held="$(gh release view "$(row "${rel}" 2)" --repo "${repo}" \
        --json assets --jq '.assets[].name' 2> /dev/null || true)"
      if ! grep -qxF "$(row "${rel}" 3)" <<< "${held}"; then
        gone=$((gone + 1))
        echo "data status: no asset for ${rel} in ${repo}"
      fi
    fi
  done < <(rows)
  # large files that are in neither the private repository nor the manifest
  while IFS= read -r f; do
    rel="${f#"${dir}/"}"
    if [[ -z "$(row "${rel}" 5)" ]] && ! tracked "${rel}"; then
      large=$((large + 1))
      [[ ${large} -gt 10 ]] || echo "data status: over 50 MB, in no repository: ${rel}"
    fi
  done < <(find "${dir}" \( -name .git -o -name .verify -o -name .library \
    -o -name detritus -o -name .sif -o -name .quarto \) -prune \
    -o -type f -size +50M -print 2> /dev/null | LC_ALL=C sort)
  rel="data status: ${present} present, ${missing} missing, ${differ} differ"
  [[ "${REMOTE:-0}" != "1" ]] || rel="${rel}, ${gone} without an asset"
  echo "${rel}; ${large} files over 50 MB in no repository (${repo})"
}

# the names of a run: sets study, label, output, and run
run_names() {
  [[ ${#paths[@]} -eq 2 ]] || usage
  study="${paths[0]}"
  label="${paths[1]}"
  [[ "${study}" =~ ^[A-Za-z0-9][A-Za-z0-9._-]*$ &&
    "${label}" =~ ^[A-Za-z0-9][A-Za-z0-9._+-]*$ ]] ||
    stop "a study and a label are plain names: ${study} ${label}"
  output="${dir}/.sim/output"
  run="${study}-${label}"
}

pack() {
  local bad n size
  run_names
  [[ -d "${output}/${study}" && ! -L "${output}/${study}" ]] ||
    stop "no folder .sim/output/${study}"
  [[ ! -e "${output}/${run}.tar.gz" && ! -e "${output}/${run}.sha256" ]] ||
    stop ".sim/output/${run} is packed already (not overwritten): another label?"
  bad="$(find "${output}/${study}" \( -type l -o -iname '*secret*' \
    -o -name .Renviron \) | wc -l)"
  [[ "${bad}" -eq 0 ]] ||
    stop "${bad} links or files named like a secret in .sim/output/${study}"
  (cd "${output}" && find "${study}" -type f -print0) | LC_ALL=C sort -z \
    > "${scratch}/files"
  n="$(tr -cd '\0' < "${scratch}/files" | wc -c)"
  [[ "${n}" -gt 0 ]] || stop ".sim/output/${study} has no files"
  if [[ ${dry} -eq 1 ]]; then
    echo "data pack (dry run): ${n} files as .sim/output/${run}.tar.gz"
    return 0
  fi
  (cd "${output}" && xargs -0 sha256sum < "${scratch}/files") > "${scratch}/list"
  tar -C "${output}" --null -T "${scratch}/files" -czf "${scratch}/run.tar.gz"
  mkdir "${scratch}/check"
  tar -C "${scratch}/check" -xzf "${scratch}/run.tar.gz"
  (cd "${scratch}/check" && sha256sum --quiet --strict -c "${scratch}/list") > /dev/null 2>&1 ||
    stop "the tar does not match .sim/output/${study} (is a job writing?); nothing was kept"
  cp "${scratch}/run.tar.gz" "${output}/${run}.tar.gz"
  cmp -s "${scratch}/run.tar.gz" "${output}/${run}.tar.gz" || {
    rm -f "${output}/${run}.tar.gz"
    stop "the copy to .sim/output failed; nothing was kept"
  }
  cp "${scratch}/list" "${output}/${run}.sha256"
  size="$(stat -c %s "${output}/${run}.tar.gz")"
  echo "data pack: ${n} files, ${size} bytes: .sim/output/${run}.tar.gz and .sha256"
  [[ "${size}" -lt "${limit}" ]] ||
    echo "data pack: 2 GB or more: split it before a put (sim-split.sh split)"
}

unpack() {
  local n
  run_names
  [[ -f "${output}/${run}.tar.gz" && -f "${output}/${run}.sha256" ]] ||
    stop "no .sim/output/${run}.tar.gz with its .sha256 (rp data get ${name})"
  if [[ -e "${output}/${study}" ]]; then
    rmdir "${output}/${study}" 2> /dev/null ||
      stop ".sim/output/${study} holds files: move it first"
  fi
  # next to its place, so that the last step is a rename
  part="$(mktemp -d "${output}/.unpack.XXXXXX")"
  tar -C "${part}" -xzf "${output}/${run}.tar.gz"
  (cd "${part}" && sha256sum --quiet --strict -c "${output}/${run}.sha256") 2> /dev/null ||
    stop "the files of ${run} do not match their SHA-256; nothing was kept"
  n="$(find "${part}" -type f | wc -l)"
  [[ "${n}" -eq "$(wc -l < "${output}/${run}.sha256")" && -d "${part}/${study}" ]] ||
    stop "${run}.tar.gz does not hold the files of its list; nothing was kept"
  mv "${part}/${study}" "${output}/${study}"
  echo "data unpack: ${n} files in .sim/output/${study}"
}

# the staged assets and the downloads; removed at the end
scratch="$(mktemp -d)"
part=""
trap 'rm -rf "${scratch:?}"; [[ -z "${part}" ]] || rm -rf "${part:?}"' EXIT
"${verb}"
