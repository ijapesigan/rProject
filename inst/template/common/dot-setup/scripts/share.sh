#!/usr/bin/env bash

# Share the clean copy of a manuscript with the co-authors, through the
# share repository (.setup/repo/share-github.md) and its Overleaf project.
# Run it on the host, in the project, where SSH keys work:
#   bash .setup/scripts/share.sh <image> <stem> [share|noword|pull|done]
# share (default): make share FILE=<stem> (LatexClean, the PDFs in
#   <stem>/pdf/, the Word copy in <stem>/word/, commit), then push; then
#   click "Pull GitHub changes into Overleaf" in the share project.
#   noword: the same, without word/ (the PDFs are always shared).
# pull: after "Push Overleaf changes to GitHub", make sharepull FILE=<stem>
#   (the edits in .setup/latex/clean/<stem>-incoming/).
# done: after the edits are ported, make sharepull FILE=<stem> DONE=TRUE.
# The clone is <work>/share/<project>, outside the project.
# A Word copy that comes back: make wordpull FILE=<stem> DOCX=<file>.
# A share repository with a mirror (.setup/repo/share-mirror.md: the address
# of a second private repository, or none): the same commit is pushed there,
# also when there is nothing to push to GitHub. A failed mirror push does not
# fail the share: share again, later.

set -Eeuo pipefail

if [[ $# -lt 2 ]]; then
  sed -n '3,19p' "$0" >&2
  exit 2
fi
image="$1"
stem="$2"
action="${3:-share}"
if [[ ! -f "${image}" ]]; then
  echo "share.sh: no image ${image}" >&2
  exit 2
fi
# a review is confidential: it has no repository
if grep -q '^type <- "review"' .setup/scripts/project.R 2> /dev/null; then
  echo "share.sh: a review is local only" >&2
  exit 1
fi
if [[ ! -f .setup/repo/share-github.md ]]; then
  echo "share.sh: no .setup/repo/share-github.md (owner/repo)" >&2
  exit 1
fi
repo="$(tr -d '[:space:]' < .setup/repo/share-github.md)"
if [[ ! "${repo}" =~ ^[A-Za-z0-9._-]+/[A-Za-z0-9._-]+$ ]]; then
  echo "share.sh: .setup/repo/share-github.md is not owner/repo" >&2
  exit 1
fi
project="$(sed -n 's/^project <- "\(.*\)"$/\1/p' .setup/scripts/project.R | head -n 1)"
project="${project:-$(basename "$(pwd)")}"
clone="$(dirname "$(pwd)")/share/${project}"
binds=(-B "${HOME}/work:$(readlink -f "${HOME}/work")")
if [[ -d /scratch/ibp5092 ]]; then
  binds+=(-B /scratch/ibp5092)
fi
envs=()
if [[ "${action}" == "noword" ]]; then
  envs=(--env RPROJECT_SHARE_WORD=FALSE)
fi
run() {
  apptainer exec "${binds[@]}" ${envs[@]+"${envs[@]}"} "${image}" "$@"
}

# the mirror gets the commit that the share repository has
mirror_push() {
  local mirror="" branch
  if [[ -f .setup/repo/share-mirror.md ]]; then
    mirror="$(head -n 1 .setup/repo/share-mirror.md | tr -d '[:space:]')"
  fi
  [[ -n "${mirror}" && "${mirror}" != "none" ]] || return 0
  branch="$(git -C "${clone}" symbolic-ref --short HEAD)"
  if timeout -k 5 600 git -C "${clone}" push -q "${mirror}" \
    "HEAD:refs/heads/${branch}" > /dev/null 2>&1 < /dev/null; then
    echo "share.sh: mirror at $(git -C "${clone}" rev-parse --short=7 HEAD) (${mirror})"
  else
    echo "share.sh: mirror NOT pushed (${mirror}): share again, later"
  fi
}

# the clone, at the share repository's head
if [[ -d "${clone}/.git" ]]; then
  git -C "${clone}" fetch -q origin
  if git -C "${clone}" rev-parse -q --verify '@{upstream}' > /dev/null; then
    git -C "${clone}" reset -q --hard '@{upstream}'
  fi
else
  mkdir -p "$(dirname "${clone}")"
  git clone -q "git@github.com:${repo}.git" "${clone}"
fi

case "${action}" in
  share | noword)
    run make share FILE="${stem}"
    if git -C "${clone}" rev-parse -q --verify '@{upstream}' > /dev/null &&
      [[ -z "$(git -C "${clone}" log --oneline '@{upstream}..HEAD')" ]]; then
      echo "share.sh: nothing to push."
      mirror_push
      exit 0
    fi
    git -C "${clone}" push -q -u origin HEAD
    echo "share.sh: pushed $(git -C "${clone}" log --oneline -1)"
    mirror_push
    echo "Now click \"Pull GitHub changes into Overleaf\" in the share project."
    ;;
  pull)
    run make sharepull FILE="${stem}"
    ;;
  done)
    run make sharepull FILE="${stem}" DONE=TRUE
    ;;
  *)
    echo "share.sh: action must be share, noword, pull, or done" >&2
    exit 2
    ;;
esac
