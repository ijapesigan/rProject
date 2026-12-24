#!/usr/bin/env bash
# rp-common.sh sets src, root, and work
# shellcheck disable=SC1091,SC2154
# rp sif-pin: pin a project's image by digest (spec 2026-12-23-sif-pin). It
# writes the project's .sif/pull.sh from the template
# (inst/template/once/sif-pull.sh) with the digest it is given: never a tag,
# and no registry is asked. It is the only step that moves a pin, and it
# does not pull: .sim/make.sh (or "bash .sif/pull.sh") makes the image file,
# ~/work/sif/<name>-<the first 12 characters of the digest>.sif.
# Usage: bash .verify/.setup/scripts/rp sif-pin <project> [<image>] [<folder>]
#        bash .verify/.setup/scripts/rp sif-pin         the image files that
#          no project's pull.sh names (candidates to delete; read-only)
#   <project>  a folder next to rProject
#   <image>    <namespace>/<name>@sha256:<digest>. Without it, pull.sh is
#              written again from the template with the pin it holds.
#   <folder>   where the image file lives, an absolute path (for example
#              /scratch/<user>/sif: a pinned image can be pulled again
#              after a purge). Without it: the folder pull.sh names now;
#              for a new pin, /scratch/<user>/sif where /scratch/<user>
#              exists (RP_SCRATCH), else ~/work/sif.
# pull.sh is tracked: send it with the project's next change set.
set -Eeuo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=.setup/scripts/rp-common.sh
source "${here}/rp-common.sh"

stop() {
  echo "sif-pin: $*" >&2
  exit 1
}
pattern='docker://[A-Za-z0-9_./-]+@sha256:[0-9a-f]{64}'

# the image files named by a digest that no pull.sh names
unused() {
  local f named count=0
  named="$(cat "${work}"/*/.sif/pull.sh 2> /dev/null |
    grep -oE "${pattern}" | sed -E 's|.*/([^/@]+)@sha256:(.{12}).*|\1-\2.sif|' |
    sort -u || true)"
  for f in "${HOME}/work/sif"/*-????????????.sif \
    "${RP_SCRATCH:-/scratch/${USER}}/sif"/*-????????????.sif; do
    [[ -f "${f}" && "${f##*/}" =~ -[0-9a-f]{12}\.sif$ ]] || continue
    if ! grep -qxF "${f##*/}" <<< "${named}"; then
      count=$((count + 1))
      echo "sif-pin: no pull.sh names ${f}"
    fi
  done
  echo "sif-pin: ${count} image files that no pull.sh names" \
    "(~/work/sif, ${RP_SCRATCH:-/scratch/${USER}}/sif)"
}

name="${1:-}"
image="${2:-}"
folder="${3:-}"
if [[ "${image}" == /* ]]; then
  folder="${image}"
  image=""
fi
if [[ $# -eq 0 ]]; then
  unused
  exit 0
fi
[[ $# -le 3 && ( -z "${folder}" || "${folder}" == /* ) ]] ||
  {
    echo "usage: rp sif-pin [<project> [<image>@sha256:<digest>] [</folder>]]" >&2
    exit 2
  }
name="${name%/}"
dir="${work}/${name}"
[[ -d "${dir}" && "${name}" != */* ]] || stop "no project ${dir}"
pull="${dir}/.sif/pull.sh"
template="${src}/inst/template/once/sif-pull.sh"
[[ -f "${template}" ]] || stop "no ${template}"
[[ ! -f "${dir}/.sif/build.sh" ]] ||
  stop "${name} has .sif/build.sh (an image built here): no pull.sh"

# the pin pull.sh holds now
old=""
if [[ -f "${pull}" ]]; then
  old="$(grep -oE "${pattern}" "${pull}" | head -n 1 || true)"
  old="${old#docker://}"
fi
# the folder is read and written as it is: ${HOME} is expanded when pull.sh
# runs
# shellcheck disable=SC2016
{
  if [[ -z "${folder}" && -f "${pull}" ]]; then
    folder="$(sed -n 's/^SIF_DIR=\${SIF_DIR:-\(.*\)}$/\1/p' "${pull}" |
      head -n 1)"
  fi
  scratch="${RP_SCRATCH:-/scratch/${USER}}"
  [[ -n "${folder}" || ! -d "${scratch}" ]] || folder="${scratch}/sif"
  [[ -n "${folder}" ]] || folder='${HOME}/work/sif'
}
[[ -n "${image}" ]] || image="${old}"
[[ -n "${image}" ]] ||
  stop "${name}/.sif/pull.sh holds no digest: give" \
    "<namespace>/<name>@sha256:<digest>"
image="${image#docker://}"
[[ "${image}" =~ ^[a-z0-9_.-]+(/[a-z0-9_.-]+)+@sha256:[0-9a-f]{64}$ ]] ||
  stop "not <namespace>/<name>@sha256:<digest> (a tag is not a pin): ${image}"
repository="${image%@*}"
digest="${image##*@}"
short="${digest#sha256:}"

mkdir -p "${dir}/.sif"
new="$(mktemp "${dir}/.sif/.pull.XXXXXX")"
sed -e "s|@NAME@|${repository##*/}|" -e "s|@REPOSITORY@|${repository}|" \
  -e "s|@DIGEST@|${short}|" -e "s|@SIF_DIR@|${folder}|" \
  "${template}" > "${new}"
chmod 644 "${new}"
state="unchanged"
if [[ ! -f "${pull}" ]]; then
  state="new"
elif ! cmp -s "${new}" "${pull}"; then
  state="rewritten"
fi
if [[ "${state}" == "unchanged" ]]; then
  rm -f "${new}"
else
  mv -f "${new}" "${pull}"
fi
file="$(bash "${pull}" --file)"
there="not there yet"
[[ ! -f "${file}" ]] || there="there"
echo "sif-pin: ${name}: ${repository}; pin ${old##*@} -> ${digest}"
echo "sif-pin: ${name}/.sif/pull.sh ${state}; nothing pulled;" \
  "image file ${file} (${there})"
