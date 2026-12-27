#!/usr/bin/env bash
# Sourced by pub.sh and build-docs.sh, not run.
# gh_as <owner> <gh arguments>: one gh command as the login of <owner>, for
# what the active login (jeksterslab-psu) may not do on a public repository:
# start or rerun a workflow. Never for a push.
# The active login does not change. The token is in the environment of that one
# command only: it is never printed, logged, or written to a file.
# It fails, and says what to do, when gh has no login for <owner>.

gh_as() {
  local owner=$1 token
  local bin="${gh:-gh}"
  shift
  if ! token="$("${bin}" auth token --hostname github.com --user "${owner}" \
    2> /dev/null)" || [[ -z "${token}" ]]; then
    echo "gh has no login for ${owner}: run \"gh auth login\" as ${owner}," \
      "then \"gh auth switch --user jeksterslab-psu\"" >&2
    return 1
  fi
  GH_TOKEN="${token}" "${bin}" "$@"
}
