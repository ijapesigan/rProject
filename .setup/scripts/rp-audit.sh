#!/usr/bin/env bash
# rp-common.sh sets src, root, work, project, and fallback
# shellcheck disable=SC1091,SC2154
# rp audit: is the private repository enough to continue a project? (specs
# 2026-12-23-scratch-files, part 2, and 2026-12-24-mirror, part 2). Each file
# of the project's folder is compared, byte by byte, with the pushed state as
# pulled (HEAD of the .verify clone), and is one of: the same; different;
# rebuilt by make when the repository does not hold it (.library, detritus,
# the sites, the clones, man/, the PDFs and figures, the files of the
# template, the copies of library files, the images of .sif/); listed (a row
# of .setup/repo/local-only.tsv or of the data manifest .setup/repo/data.tsv);
# or only here. A project passes when .verify is the pushed state, no file
# differs, and nothing is only here.
# A PDF that a build wrote again differs here in its bytes though only its
# dates changed: Verify() and Log() call it the same (no R on the host, so
# the audit cannot tell). Its row says so ("PDF: compare with Verify()"), and
# the line counts such rows: they are no missed send by themselves.
# The files that are only here are grouped by folder: the highest folder that
# holds no file of the repository, then the deepest folder all of its
# only-here files share; in a folder that also holds files of the repository,
# each file is its own row.
# Usage: bash .verify/.setup/scripts/rp audit [<project> | all] [--write]
#   (no argument)  the project of the current folder
#   <project>      a folder next to rProject
#   all            every folder next to rProject (not tmp, share, jobs,
#                  claude-work), one row each
#   --write        one project only: add a row to .setup/repo/local-only.tsv
#                  for each folder or file that is only here, with a guessed
#                  kind and "TODO" as the place. A row counts once the user
#                  replaces its TODO (the row of what is sent or deleted
#                  instead is removed); the file goes out with the next send.
#   REMOTE=1       also ask the private repository for its newest commit
#                  (git ls-remote; nothing is fetched). Without it, .verify is
#                  compared with what the last pull (verify.sh) saw.
# local-only.tsv (tab-separated, with a header): path (a file, or a folder for
# all that is in it), kind (rebuilt by make, cache, simulation output, private
# data, external data, image, machine, ...), where (the place of the real
# copy; "none" for what may be lost).
# Read-only, except --write. Nothing is pulled. A file whose path has
# "secrets" in it, a .Renviron, and a .Rhistory are named and never opened.
# Prints one line. The tables: <work>/tmp/YYYY-MM-DD-audit.tsv (one row per
# project) and YYYY-MM-DD-audit.detail.tsv (project, kind, path, note); for
# one project, YYYY-MM-DD-audit.<project>.tsv and .detail.tsv.
# RP_TODAY replaces today's date (tests).
set -Eeuo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=.setup/scripts/rp-common.sh
source "${here}/rp-common.sh"

stop() {
  echo "audit: $*" >&2
  exit 1
}
usage() {
  echo "usage: rp audit [<project> | all] [--write]" >&2
  exit 2
}

write=0
name=""
for arg in "$@"; do
  case "${arg}" in
    --write) write=1 ;;
    -*) usage ;;
    *)
      [[ -z "${name}" ]] || usage
      name="${arg%/}"
      ;;
  esac
done
if [[ -z "${name}" ]]; then
  [[ ${fallback} -eq 0 ]] ||
    stop "no project.R here or above: rp audit <project> | all"
  name="$(basename "${project}")"
fi
[[ "${name}" != */* && "${name}" != .* ]] || usage
if [[ "${name}" == "all" ]]; then
  [[ ${write} -eq 0 ]] || stop "--write takes one project, not all"
else
  [[ -d "${work}/${name}" ]] || stop "no folder ${work}/${name}"
  [[ ${write} -eq 0 || -d "${work}/${name}/.setup" ]] ||
    stop "--write: ${name} has no .setup/"
fi

today="${RP_TODAY:-$(date +%F)}"
mkdir -p "${work}/tmp"
if [[ "${name}" == "all" ]]; then
  table="${work}/tmp/${today}-audit.tsv"
  detail="${work}/tmp/${today}-audit.detail.tsv"
else
  table="${work}/tmp/${today}-audit.${name}.tsv"
  detail="${work}/tmp/${today}-audit.${name}.detail.tsv"
fi
list_header=$'path\tkind\twhere'
scratch="$(mktemp -d)"
trap 'rm -rf "${scratch:?}"' EXIT

# The state of the clone: "as pulled" or "current" (REMOTE=1) is the pushed
# state; anything else is named. Sets verify_state, head, and pulled.
verify_state=""
head=""
pulled=""
clone_state() {
  local clone="$1/.verify" up="" there=""
  head=""
  pulled=""
  if [[ ! -d "${clone}/.git" ]]; then
    verify_state="no .verify"
    return 0
  fi
  if ! head="$(git -C "${clone}" rev-parse --verify -q HEAD 2> /dev/null)"; then
    head=""
    verify_state="broken .verify"
    return 0
  fi
  if [[ -f "${clone}/.git/FETCH_HEAD" ]]; then
    pulled="$(date -r "${clone}/.git/FETCH_HEAD" +%F)"
  fi
  if [[ "${REMOTE:-0}" == "1" ]]; then
    # no login or no network: the remote is not read, and the row says so
    there="$(GIT_TERMINAL_PROMPT=0 git -C "${clone}" ls-remote origin HEAD \
      2> /dev/null | awk 'NR == 1 { print $1 }' || true)"
    if [[ -z "${there}" ]]; then
      verify_state="remote not read"
    elif [[ "${there}" != "${head}" ]]; then
      verify_state="not the newest commit"
    else
      verify_state="current"
    fi
  else
    # a clone without an upstream has nothing to compare with
    up="$(git -C "${clone}" rev-parse --verify -q '@{upstream}' \
      2> /dev/null || true)"
    if [[ -z "${up}" ]]; then
      verify_state="no upstream"
    elif [[ "${up}" != "${head}" ]]; then
      verify_state="not as pulled"
    else
      verify_state="as pulled"
    fi
  fi
  # read-only: no refresh of the clone's index
  if [[ -n "$(GIT_OPTIONAL_LOCKS=0 git -C "${clone}" status --porcelain \
    2> /dev/null | head -n 1 || true)" ]]; then
    verify_state="${verify_state}, .verify has local changes"
  fi
}

# The rows that count: local-only.tsv with a place that is not TODO, and the
# data manifest. One path per line.
listed_paths() {
  local dir="$1"
  if [[ -f "${dir}/.setup/repo/local-only.tsv" ]]; then
    awk -F '\t' 'NR > 1 && $1 != "" && $3 != "" && $3 != "TODO" {
      sub(/\/+$/, "", $1); sub(/^\.\//, "", $1); print $1 }' \
      "${dir}/.setup/repo/local-only.tsv"
  fi
  if [[ -f "${dir}/.setup/repo/data.tsv" ]]; then
    awk -F '\t' 'NR > 1 && $1 != "" { print $1 }' "${dir}/.setup/repo/data.tsv"
  fi
}

# One project: a row of the table, and its rows of the detail table.
audit() {
  local p="$1" dir="${work}/$1" t="${scratch}/one" result="pass"
  rm -rf "${t:?}"
  mkdir -p "${t}"
  clone_state "${dir}"
  : > "${t}/tracked"
  if [[ -n "${head}" ]]; then
    # mode, blob, path (a file name with a tab or a line break is not read)
    git -C "${dir}/.verify" -c core.quotePath=false ls-tree -r HEAD |
      sed 's/^\([0-9]*\) [a-z]* \([0-9a-f]*\)\t/\1\t\2\t/' > "${t}/tracked"
  fi
  listed_paths "${dir}" > "${t}/listed"
  # type, bytes, path: names and sizes only; no file is opened here
  (cd "${dir}" && find . -mindepth 1 \( -type f -o -type l \) \
    -printf '%y\t%s\t%P\n' 2> /dev/null || true) > "${t}/found"
  # the files the template writes (any type), and the sources of the copies
  : > "${t}/written"
  if [[ -f "${src}/inst/template/manifest.tsv" ]]; then
    awk -F '\t' 'NR > 1 { print $3 }' "${src}/inst/template/manifest.tsv" \
      > "${t}/written"
  fi
  grep -E $'\t''\.setup/(r-dependencies|cpp|vignettes)/' "${t}/found" \
    > "${t}/sources" || true # none is no error
  awk -F '\t' -v t="${t}" '
    BEGIN {
      n = split(".library .verify .git .quarto detritus .Rproj.user " \
        "pkgdown quarto docs .claude", r, " ")
      for (i = 1; i <= n; i++) rebuilt[r[i]] = 1
      files = same = differ = made = listed = only = secret = bytes = 0
    }
    # what make and the template write, when the repository does not hold it
    function is_made(rel, top, name) {
      if (top in rebuilt || top ~ /\.Rcheck$/ || rel in written) return 1
      if (rel ~ /^(man|\.setup\/build|\.setup\/latex\/(pdf|figures))\//) {
        return 1
      }
      if (rel ~ /^(NAMESPACE|README\.md|CITATION\.cff|LICENSE|LICENSE\.md)$/ ||
        rel ~ /^(\.Rbuildignore|\.Rprofile|project\.Rproj|AGENTS\.md)$/ ||
        rel ~ /^(CLAUDE\.md|\.github\/copilot-instructions\.md)$/ ||
        rel ~ /^(R\/RcppExports\.R|src\/RcppExports\.cpp|data\/[^\/]*\.rda)$/ ||
        name ~ /^(bib|quarto|vignettes)\.bib$/) {
        return 1
      }
      # a copy of a file of a library, and a precompiled vignette
      if (top == "R" && ("r:" name) in copy) return 1
      if (top == "src" && (("c:" name) in copy || name ~ /\.(o|so)$/)) return 1
      if (top == "vignettes" && ("v:" name ".orig") in copy) return 1
      # an image comes back by .sif/pull.sh, or is kept outside the project
      if (top == ".sif" && name ~ /\.sif$/) return 1
      return 0
    }
    # the deepest folder two folders share (both are below one folder)
    function shared(a, b, x, y, i, n, out) {
      n = split(a, x, "/")
      split(b, y, "/")
      out = ""
      for (i = 1; i <= n; i++) {
        if (x[i] != y[i]) break
        out = (i > 1) ? out "/" x[i] : x[i]
      }
      return out
    }
    FILENAME == t "/listed" { list[$1] = 1; next }
    FILENAME == t "/tracked" {
      mode[$3] = $1
      blob[$3] = $2
      # every folder above a tracked file holds a tracked file
      q = $3
      while (sub(/\/[^\/]*$/, "", q)) tdir[q] = 1
      next
    }
    FILENAME == t "/written" { written[$1] = 1; next }
    FILENAME == t "/sources" {
      k = split($3, part, "/")
      if ($3 ~ /^\.setup\/r-dependencies\/[^\/]+\/[^\/]+$/) {
        copy["r:" part[k]] = 1
      } else if ($3 ~ /^\.setup\/cpp\/[^\/]+$/) {
        copy["c:" part[k]] = 1
      } else if ($3 ~ /^\.setup\/vignettes\/[^\/]+$/) {
        copy["v:" part[k]] = 1
      }
      next
    }
    {
      files++
      rel = $3
      for (i = 4; i <= NF; i++) rel = rel "\t" $i
      m = split(rel, part, "/")
      top = (m > 1) ? part[1] : ""
      base = tolower(part[m])
      if (top == ".verify" || top == ".git") { made++; next }
      if (rel ~ /secrets|Secrets|SECRETS/ || base == ".renviron" ||
        base == ".rhistory") {
        secret++
        print "secret name\t" rel "\tnot opened" > (t "/rows")
        next
      }
      if (rel in blob) {
        if (mode[rel] == "120000") {
          # a link: the same when it is a link here too
          if ($1 == "l") { same++ } else {
            differ++
            print "differs\t" rel "\ta link in the repository" > (t "/rows")
          }
        } else if (mode[rel] == "160000" || $1 == "l") {
          same++
        } else {
          print rel > (t "/paths")
          print blob[rel] > (t "/blobs")
        }
        next
      }
      if (is_made(rel, top, part[m])) { made++; next }
      hit = 0
      q = rel
      while (1) {
        if (q in list) { hit = 1; break }
        if (!sub(/\/[^\/]*$/, "", q)) break
      }
      if (hit) { listed++; next }
      only++
      bytes += $2
      # the highest folder above the file that holds no tracked file; the
      # file itself when every folder above it holds one
      key = rel
      q = ""
      for (i = 1; i < m; i++) {
        q = (i > 1) ? q "/" part[i] : part[i]
        if (!(q in tdir)) { key = q; break }
      }
      count[key]++
      size[key] += $2
      loose[key] = (key == rel)
      dir = rel
      sub(/\/[^\/]*$/, "", dir)
      if (key == rel) {
        deep[key] = rel
      } else if (!(key in deep)) {
        deep[key] = dir
      } else {
        deep[key] = shared(deep[key], dir)
      }
    }
    END {
      for (k in count) {
        printf "%d\t%s\t%.1f\t%d\n", count[k], deep[k], size[k] / 1e6, \
          loose[k] > (t "/groups")
      }
      printf "%d\t%d\t%d\t%d\t%d\t%d\t%d\t%.1f\n", files, made, same, \
        differ, listed, only, secret, bytes / 1e6 > (t "/counts")
    }' "${t}/listed" "${t}/tracked" "${t}/written" "${t}/sources" "${t}/found"
  local files made same differ listed only secret mb got=0 unread=0
  IFS=$'\t' read -r files made same differ listed only secret mb < "${t}/counts"
  # byte by byte: the blob of each tracked file, as git would store it
  if [[ -s "${t}/paths" ]]; then
    (cd "${dir}" && git hash-object --no-filters --stdin-paths \
      < "${t}/paths" 2> /dev/null || true) > "${t}/here"
    got="$(wc -l < "${t}/here")"
    unread=$(($(wc -l < "${t}/paths") - got))
    paste "${t}/blobs" "${t}/here" "${t}/paths" 2> /dev/null |
      awk -F '\t' -v got="${got}" -v t="${t}" '
        NR > got { print "unreadable\t" $3 "\t" >> (t "/rows"); next }
        $1 != $2 {
          n++
          note = ""
          if (tolower($3) ~ /\.pdf$/) {
            pdf++
            note = "PDF: compare with Verify() (a rebuilt PDF differs in " \
              "its dates only)"
          }
          print "differs\t" $3 "\t" note >> (t "/rows")
        }
        END { print n + 0 > (t "/changed"); print pdf + 0 > (t "/pdf") }'
    pdfs=$((pdfs + $(cat "${t}/pdf")))
    differ=$((differ + $(cat "${t}/changed") + unread))
    same=$((same + got - $(cat "${t}/changed")))
  fi
  # the folders that are only here, largest first
  local top3=""
  if [[ -s "${t}/groups" ]]; then
    sort -t $'\t' -k 1,1nr -k 2,2 "${t}/groups" > "${t}/sorted"
    awk -F '\t' '{
      note = $1 " files, " $3 " MB"
      print "only here\t" $2 "\t" note }' "${t}/sorted" >> "${t}/rows"
    top3="$(awk -F '\t' 'NR <= 3 {
      printf "%s%s (%d)", (NR > 1 ? "; " : ""), $2, $1 }' "${t}/sorted")"
  fi
  if [[ ${write} -eq 1 && -s "${t}/groups" ]]; then
    propose "${dir}" "${t}"
  fi
  case "${verify_state}" in
    "as pulled" | "current") ;;
    *) result="check" ;;
  esac
  [[ ${differ} -eq 0 && ${only} -eq 0 ]] || result="check"
  printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "${p}" \
    "${result}" "${verify_state}" "${head:0:7}" "${pulled}" "${files}" \
    "${made}" "${same}" "${differ}" "${listed}" "${only}" "${mb}" \
    "${secret}" "${top3}" >> "${table}"
  if [[ -f "${t}/rows" ]]; then
    awk -v p="${p}" '{ print p "\t" $0 }' "${t}/rows" >> "${detail}"
  fi
}

# --write: a row for each folder or file that is only here and has none yet
added=0
# the PDFs among the files that differ (one project)
pdfs=0
propose() {
  local dir="$1" t="$2" list="$1/.setup/repo/local-only.tsv"
  mkdir -p "${dir}/.setup/repo"
  [[ -f "${list}" ]] || echo "${list_header}" > "${list}"
  awk -F '\t' '
    NR == FNR {
      if (FNR > 1) { sub(/\/+$/, "", $1); have[$1] = 1 }
      next
    }
    # the records of the repository are sent, not listed
    !($2 in have) && $2 !~ /^\.setup\/repo(\/|$)/ {
      kind = "unknown"
      if ($2 ~ /^\.sim\//) kind = "simulation output"
      else if ($2 ~ /^\.setup\/data-private/) kind = "private data"
      else if ($2 ~ /^\.setup\/data-external/) kind = "external data"
      else if ($2 ~ /^\.setup\/data-cache/ || $2 ~ /_cache$/) kind = "cache"
      else if ($2 ~ /^\.sif/) kind = "image"
      print $2 "\t" kind "\tTODO"
    }' "${list}" "${t}/sorted" > "${t}/new"
  added="$(wc -l < "${t}/new")"
  cat "${t}/new" >> "${list}"
}

printf 'project\tresult\tverify\thead\tpulled\tfiles\trebuildable\tsame\t' \
  > "${table}"
printf 'differ\tlisted\tlocal_only\tlocal_only_mb\tsecret_names\t' >> "${table}"
printf 'top_local_only\n' >> "${table}"
printf 'project\tkind\tpath\tnote\n' > "${detail}"

if [[ "${name}" == "all" ]]; then
  for d in "${work}"/*/; do
    p="$(basename "${d}")"
    case "${p}" in
      tmp | share | jobs | claude-work) continue ;;
    esac
    audit "${p}"
  done
  awk -F '\t' -v table="${table}" '
    NR > 1 {
      n++
      if ($2 == "pass") pass++
      differ += $9
      only += $11
      mb += $12
    }
    END {
      printf "audit: %d folders: %d pass, %d to check; %d files differ, " \
        "%d only here (%.1f MB); table: %s\n", n, pass, n - pass, differ, \
        only, mb, table
    }' "${table}"
else
  audit "${name}"
  line="$(awk -F '\t' 'NR == 2 {
    printf "audit: %s: %s; .verify %s%s; %d files: %d same, %d differ, " \
      "%d rebuilt by make, %d listed, %d only here (%s MB), %d secret names", \
      $1, $2, $3, ($4 == "" ? "" : " (" $4 ")"), $6, $8, $9, $7, $10, $11, \
      $12, $13 }' "${table}")"
  if [[ ${pdfs} -gt 0 ]]; then
    line="${line}; ${pdfs} of the files that differ are PDFs (a rebuilt PDF"
    line="${line} differs in its dates only: Verify() tells)"
  fi
  if [[ ${write} -eq 1 ]]; then
    line="${line}; ${added} rows added to .setup/repo/local-only.tsv"
    [[ "${added}" == "0" ]] || line="${line} (replace each TODO)"
  fi
  echo "${line}; details: ${detail}"
fi
