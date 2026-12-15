#!/usr/bin/env bash
# Shared by the rp-*.sh scripts; sourced, not run.
# src: the clone or project that holds this file.
# root: the project (src without a trailing /.verify).
# work: the folder of the projects.

# work and template are used by the sourcing script
# shellcheck disable=SC2034
{
  src="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
  root="${src%/.verify}"
  work="$(dirname "${root}")"
  template="${src}/inst/template/package/dot-setup/scripts"
}
