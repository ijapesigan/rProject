#! /bin/bash

###############################################################################
# The project's image, pinned by digest.
#
# Written by "rp sif-pin <project> <namespace>/<name>@sha256:<digest>"
# (rProject, inst/template/once/sif-pull.sh), the only step that changes the
# digest; this file is tracked in the private repository, so the pin travels
# with the project.
#
# Usage:
#   bash pull.sh         # from any folder; about 40 minutes for a 4 GB image
#   bash pull.sh --file  # print the path of the image file; nothing is made
#
# Description:
#   The image file is named by the digest: ${SIF_DIR}/<name>-<the first 12
#   characters of the digest>.sif, so a pin never replaces the image of
#   another pin. When ${SIF_DIR}/<name>.sif already is the pinned image, the
#   file is a hard link to it (nothing is pulled); otherwise it is built
#   from the pinned reference, and kept only when the build succeeded. The
#   project's .sif/<name>.sif is a link to it. .sim/make.sh runs this when
#   the image file is missing or was built from another digest.
#
# Settings (environment variables):
#   SIF_DIR            where the image file lives; the default is the folder
#                      "rp sif-pin" wrote below (~/work/sif, or a folder
#                      that may be purged, such as /scratch/<user>/sif: a
#                      pinned image can be pulled again)
#   APPTAINER_TMPDIR   temporary build files; give a folder on the node's
#                      local disk (.sim/make.sh does)
###############################################################################

set -Eeuo pipefail

SIF_NAME=@NAME@.sif
REFERENCE=docker://@REPOSITORY@@sha256:@DIGEST@

SIF_DIR=${SIF_DIR:-@SIF_DIR@}
HERE=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
DIGEST=${REFERENCE##*@}
SHORT=${DIGEST#sha256:}
FILE=${SIF_DIR}/${SIF_NAME%.sif}-${SHORT:0:12}.sif
NEW=${SIF_DIR}/.new-$$-${SIF_NAME}
if [ "${1:-}" = "--file" ]; then
  echo "${FILE}"
  exit 0
fi
mkdir -p "${SIF_DIR}"
trap 'rm -f "${NEW}"' EXIT

# the digest an image file was built from
Digest() {
  if [ -f "$1" ]; then
    apptainer inspect --labels "$1" 2>/dev/null |
      awk '$1 == "org.opencontainers.image.base.digest:" { print $2 }' || true
  fi
}

if [ "$(Digest "${FILE}")" = "${DIGEST}" ]; then
  echo "pull.sh: ${FILE} is the pinned image"
elif [ "$(Digest "${SIF_DIR}/${SIF_NAME}")" = "${DIGEST}" ]; then
  # the image is there under its plain name: a link, no second copy
  ln -f "${SIF_DIR}/${SIF_NAME}" "${FILE}" ||
    cp -f "${SIF_DIR}/${SIF_NAME}" "${FILE}"
else
  # no binds in a build (a bind fails in %post); one processor and 1 GB for
  # mksquashfs, so the build fits a small job
  env -u APPTAINER_BIND apptainer build \
    --force \
    --disable-cache \
    --mksquashfs-args "-processors 1 -mem 1024M" \
    "${NEW}" \
    "${REFERENCE}"
  mv -f "${NEW}" "${FILE}"
fi
if [ "$(readlink -f "${HERE}/${SIF_NAME}")" != \
  "$(readlink -f "${FILE}")" ]; then
  ln -sfn "${FILE}" "${HERE}/${SIF_NAME}"
fi
echo "pull.sh: ${FILE} (${DIGEST})"
