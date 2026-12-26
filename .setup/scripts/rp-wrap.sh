#!/usr/bin/env bash
# the variables come from rp-common.sh, which CI's ShellCheck does not follow
# shellcheck disable=SC1091,SC2154
# The end of a session: check the log and the handoff, write claude.txt, send
# the change set (send.sh pushes to the private repository), and report. The
# agent writes the handoff and the commit message before it, and runs it once
# the change set's checks pass. In a review, or without a topic: claude.txt
# only. Before "ready" it lists the project's folders in <work>/tmp (those
# whose OWNER file names the project), with their file counts: one the handoff
# names (tmp/<name>) is kept, the others are the session's to remove. Nothing
# is removed here.
# Before the send it packs the old logs and the closed specs (rp pack; not for
# a fix-up, whose list make log does not write) and, when it packed any,
# refreshes the file list of the log (make log UPDATE=TRUE in the image), so
# that the packing goes with this send. RP_PACK=0 skips it.
# Usage, in the project: bash ../rProject/.verify/.setup/scripts/rp wrap <topic> [--fixup]
#   (in rProject: bash .verify/.setup/scripts/rp wrap <topic>; a review, or
#   a session with nothing to send: rp wrap)
#   IMAGE     default ~/work/sif/docs.sif
#   SESSIONS  Claude Code's projects folder (default ~/.claude/projects)
set -Eeuo pipefail

# shellcheck source=rp-common.sh
source "$(dirname "${BASH_SOURCE[0]}")/rp-common.sh"

stop() {
  echo "rp wrap: $*" >&2
  exit 1
}

if [[ ${fallback} -eq 1 ]]; then
  stop "no project.R here or above: nothing was sent"
fi
cd "${project}"
handoff=".setup/ai/handoff.md"

# cd and the newest five sessions of this folder; other agents' lines stay
write_sessions() {
  local out=".setup/notes/claude.txt" folder others="" ids
  folder="${SESSIONS:-${HOME}/.claude/projects}/${project//[^A-Za-z0-9]/-}"
  # no transcripts on this machine: ls fails, and the file stays as it is
  # the names are session IDs, and ls sorts them by time
  # shellcheck disable=SC2012
  ids="$(ls -t "${folder}"/*.jsonl 2> /dev/null | head -n 5 || true)"
  if [[ -z "${ids}" ]]; then
    echo "claude.txt: no sessions in ${folder}; not changed"
    return 0
  fi
  if [[ -f "${out}" ]]; then
    others="$(grep -vE '^(cd |claude --resume |[[:space:]]*$)' "${out}" || true)"
  fi
  mkdir -p "$(dirname "${out}")"
  {
    echo "cd ${project}"
    sed -E 's|.*/(.*)\.jsonl$|claude --resume \1|' <<< "${ids}"
    [[ -z "${others}" ]] || echo "${others}"
  } > "${out}"
  echo "claude.txt: $(wc -l <<< "${ids}") sessions"
}

# the project's folders in <work>/tmp: kept (the handoff names it) or to remove
tmp_folders() {
  local d name count kept=0 loose=0 files=0
  for d in "${work}"/tmp/*/; do
    [[ -f "${d}OWNER" ]] || continue
    grep -qxE "project:[[:space:]]*$(basename "${project}")[[:space:]]*" \
      "${d}OWNER" || continue
    name="$(basename "${d}")"
    count="$(find "${d}" -type f | wc -l)"
    files=$((files + count))
    if grep -qF "tmp/${name}" "${handoff}"; then
      kept=$((kept + 1))
    else
      loose=$((loose + 1))
      [[ ${loose} -gt 8 ]] ||
        echo "tmp: ${name} (${count} files) is not in the handoff: remove it, or name it"
    fi
  done
  if [[ $((kept + loose)) -gt 0 ]]; then
    echo "tmp: ${kept} folders kept by the handoff, ${loose} to remove; ${files} files"
  fi
}

[[ -f "${handoff}" ]] || stop "no ${handoff}"
size="$(wc -c < "${handoff}")"
[[ ${size} -le 3072 ]] || stop "the handoff has ${size} bytes; the limit is 3072"

if [[ "$(project_type)" == "review" ]]; then
  write_sessions
  echo "a review is local only: nothing was sent"
  tmp_folders
  echo "ready: /clear, then start"
  exit 0
fi

# leaving without a send: the handoff (checked above) and claude.txt only
if [[ $# -eq 0 ]]; then
  write_sessions
  echo "no topic: nothing was sent"
  tmp_folders
  echo "ready: /clear, then start"
  exit 0
fi

topic="${1:-}"
option="${2:-}"
if [[ ! "${topic}" =~ ^[A-Za-z0-9][A-Za-z0-9._-]*$ ||
  (-n "${option}" && "${option}" != "--fixup") || $# -gt 2 ]]; then
  echo "usage: rp wrap <topic> [--fixup]" >&2
  exit 2
fi
image="${IMAGE:-${HOME}/work/sif/docs.sif}"
[[ -f "${image}" ]] || stop "no image ${image}"
[[ -f .setup/scripts/send.sh ]] || stop "no .setup/scripts/send.sh: make upgrade first"

# the newest log of the topic
log=""
for f in .setup/logs/????-??-??-"${topic}".md; do
  [[ ! -f "${f}" ]] || log="${f}"
done
[[ -n "${log}" ]] || stop "no log for ${topic}: make log TOPIC=${topic}"
# the placeholders of make log end their line with TODO
if grep -nE '(^|[ :-])TODO$' "${log}" >&2; then
  stop "${log} has a TODO"
fi

# compare with the repository as it is now
bash "${template}/verify.sh" > /dev/null || stop "cannot pull .verify"
changed="$(changed_files)"
# records and the user's list do not make a handoff out of date
other="$(grep -vE '^\.setup/(logs|todo|notes)/' <<< "${changed}" || true)"
if [[ -n "${other}" ]] && ! grep -qxF "${handoff}" <<< "${changed}"; then
  stop "the handoff is out of date: $(wc -l <<< "${other}") files changed, and it did not"
fi

write_sessions
# make log lists claude.txt only where the private repository tracks it
if ! git -C .verify ls-files --error-unmatch .setup/notes/claude.txt \
  > /dev/null 2>&1; then
  echo "claude.txt stays local: the private repository does not track it"
elif ! grep -qF '.setup/notes/claude.txt' "${log}"; then
  echo "claude.txt is not in the log: it goes with a later send"
fi

mkdir -p "${work}/tmp"
out="${work}/tmp/$(date +%F)-wrap-$(basename "${project}").log"

# the old logs and the closed specs go into the monthly archives, with this
# send: the removed files and the archives are in the log's list
if [[ -z "${option}" && "${RP_PACK:-1}" != "0" ]]; then
  status=0
  packed="$(bash "$(dirname "${BASH_SOURCE[0]}")/rp-pack.sh" 2>&1)" || status=$?
  packed="${packed##*$'\n'}"
  # 3: a file differs from its packed copy, and nothing was packed; the send
  # goes on without the packing
  [[ ${status} -eq 0 || ${status} -eq 3 ]] || stop "${packed}; nothing was sent"
  echo "${packed}"
  if [[ ${status} -eq 0 && ! "${packed}" =~ ^pack:\ 0\ logs,\ 0\ specs\  ]]; then
    binds=(-B "${HOME}/work:$(readlink -f "${HOME}/work")")
    [[ ! -d /scratch/ibp5092 ]] || binds+=(-B /scratch/ibp5092)
    apptainer exec "${binds[@]}" "${image}" make log TOPIC="${topic}" \
      UPDATE=TRUE > "${out}" 2>&1 ||
      stop "packed, but make log TOPIC=${topic} UPDATE=TRUE failed: run it," \
        "then rp wrap again; log: ${out}"
  fi
fi
before="$(git -C .verify rev-parse HEAD)"
if ! bash .setup/scripts/send.sh "${image}" "${topic}" ${option:+"${option}"} \
  > "${out}" 2>&1; then
  grep -vE '^[[:space:]]*$' "${out}" | tail -n 5 >&2 || true
  if grep -q '^send.sh: pushed ' "${out}"; then
    stop "pushed $(git -C .verify rev-parse --short=7 HEAD), but not verified; log: ${out}"
  fi
  stop "send.sh failed, and nothing was pushed; log: ${out}"
fi
if [[ "$(git -C .verify rev-parse HEAD)" == "${before}" ]]; then
  echo "nothing to push; log: ${out}"
  tmp_folders
  echo "ready: /clear, then start"
  exit 0
fi
sha="$(git -C .verify rev-parse --short=7 HEAD)"
# the user's pushes that came with the pull, and what the send overwrote
grep -E '^(O2G|overwrites): ' "${out}" || true
echo "sent: $(git -C .verify log --oneline -1)"
# the row that make verify RECORD=TRUE filled in
result="$(grep -F "| ${sha}" .setup/logs/index.md | head -n 1 |
  awk -F' *[|] *' '{ print $6 }' || true)"
echo "verify: ${result:-no result in index.md}"
if [[ "${result}" != *"all checks pass"* ]]; then
  stop "pushed, but not verified; log: ${out}"
fi
mirror="$(tr -d '[:space:]' 2> /dev/null < .setup/repo/private-overleaf.md || true)"
if [[ -n "${mirror}" && "${mirror}" != "none" ]]; then
  echo "Overleaf: click \"Pull GitHub changes into Overleaf\""
fi
tmp_folders
echo "ready: /clear, then start"
