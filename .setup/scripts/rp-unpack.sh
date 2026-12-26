#!/usr/bin/env bash
# rp unpack: print one change-set log or spec of the project to stdout, packed
# (<folder>/archive/YYYY-MM.tar.gz, by rp pack) or not. Nothing is written.
# Usage, in the project: bash ../rProject/.verify/.setup/scripts/rp unpack <file>
#   <file>: a name (2026-10-10-dotfiles.md), or .setup/logs/<name>,
#   .setup/ai/specs/<name> when a log and a spec have the same name
#   Which files are packed: grep <topic> .setup/logs/archive/index.tsv
set -Eeuo pipefail

if [[ $# -ne 1 ]]; then
  echo "usage: rp unpack <file>" >&2
  exit 2
fi
exec bash "$(dirname "${BASH_SOURCE[0]}")/rp-pack.sh" --show "$1"
