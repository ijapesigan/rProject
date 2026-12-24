#! /bin/bash

###############################################################################
# The project's image, built here: for an image that cannot be published
# (proprietary software, such as Mplus). A published image uses pull.sh
# instead ("rp sif-pin <project>"); a project has one of the two, not both.
#
# Copied from rProject (inst/template/once/sif-build.sh); set SIF_NAME. This
# file and the definition are tracked in the private repository; the image
# and the licensed installers never are.
#
# Usage:
#   bash build.sh    # from any folder
#
# Description:
#   Builds the image file from the definition next to this script
#   (<name>.def, which may copy licensed installers from a private folder
#   outside the repository) into SIF_DIR, next to the old one, and replaces
#   the old one only when the build succeeded. It records the SHA-256 of the
#   definition in ${SIF_DIR}/<name>.sif.def.sha256, and the project's .sif/
#   folder gets a link to the image. .sim/make.sh runs this when the image
#   file is missing or the definition changed since the last build.
#
# Settings (environment variables):
#   SIF_DIR            where the image file lives (default: ~/work/sif)
#   APPTAINER_TMPDIR   temporary build files; give a folder on the node's
#                      local disk (.sim/make.sh does)
###############################################################################

set -Eeuo pipefail

SIF_NAME=@NAME@.sif

SIF_DIR=${SIF_DIR:-${HOME}/work/sif}
HERE=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
DEF=${HERE}/${SIF_NAME%.sif}.def
NEW=${SIF_DIR}/.new-$$-${SIF_NAME}
if [ ! -f "${DEF}" ]; then
  echo "build.sh: no ${DEF}" >&2
  exit 1
fi
mkdir -p "${SIF_DIR}"
trap 'rm -f "${NEW}"' EXIT

# in .sif/, so that the definition's relative paths work; no binds in a
# build (a bind fails in %post)
cd "${HERE}"
STAMP=$(sha256sum < "${DEF}" | awk '{ print $1 }')
env -u APPTAINER_BIND apptainer build \
  --force \
  --disable-cache \
  --mksquashfs-args "-processors 1 -mem 1024M" \
  "${NEW}" \
  "${DEF}"
mv -f "${NEW}" "${SIF_DIR}/${SIF_NAME}"
echo "${STAMP}" > "${SIF_DIR}/${SIF_NAME}.def.sha256"
if [ "$(readlink -f "${HERE}/${SIF_NAME}")" != \
  "$(readlink -f "${SIF_DIR}/${SIF_NAME}")" ]; then
  ln -sfn "${SIF_DIR}/${SIF_NAME}" "${HERE}/${SIF_NAME}"
fi
echo "build.sh: ${SIF_DIR}/${SIF_NAME} (definition ${STAMP})"
