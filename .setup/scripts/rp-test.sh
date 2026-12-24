#!/usr/bin/env bash
# Tests of rp start, rp papers, rp wrap, rp conform-all, rp tmp-clean, rp sif-pin
# (with the image block of .sim/make.sh), and release-run.sh on throwaway projects with local
# git remotes: nothing reaches GitHub, and make is replaced by a stand-in.
# The cases run at the same time, each in its own folder.
# Usage: bash .setup/scripts/rp test
set -Eeuo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
src="${RP_SRC:-$(cd "${here}/../.." && pwd)}"
top="$(mktemp -d)"
trap 'rm -rf "${top:?}"' EXIT

# a folder of projects with rProject and the project manFoo, sent once
setup() {
  base="${top}/$1"
  work="${base}/work"
  foo="${work}/manFoo"
  remote="${base}/remote/jeksterslab-psu"
  mkdir -p "${base}/bin" "${base}/home" "${remote}" "${work}/tmp" "${work}/sif" \
    "${work}/rProject/.setup/ai/specs" "${work}/rProject/inst" \
    "${foo}/.setup/"{ai,logs,notes,repo,scripts,todo} "${foo}/R"
  ln -s "${work}" "${base}/home/work"
  cp -R "${src}/.setup/scripts" "${work}/rProject/.setup/scripts"
  cp -R "${src}/inst/template" "${work}/rProject/inst/template"
  : > "${work}/sif/docs.sif"
  unset RP_SRC
  mkdir -p "${base}/tmp"
  export TMPDIR="${base}/tmp"
  export HOME="${base}/home" PATH="${base}/bin:${PATH}"
  export RP_SCRATCH="${base}/none" SESSIONS="${base}/sessions"
  # every GitHub address becomes the local folder
  export GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_COUNT=1
  export GIT_CONFIG_KEY_0="url.${base}/remote/.insteadOf"
  export GIT_CONFIG_VALUE_0="git@github.com:"
  export GIT_AUTHOR_NAME=test GIT_AUTHOR_EMAIL=test@example.com
  export GIT_COMMITTER_NAME=test GIT_COMMITTER_EMAIL=test@example.com
  printf '#!/usr/bin/env bash\nexit 1\n' > "${base}/bin/gh"
  # make send commits the files of the log; make verify records the push
  cat > "${base}/bin/apptainer" <<'STUB'
#!/usr/bin/env bash
set -Eeuo pipefail
while [[ "$1" != "make" ]]; do shift; done
if [[ "$2" == "send" ]]; then
  log="$(ls .setup/logs/*-"${3#TOPIC=}".md)"
  sed -n 's/^- \(\.setup.*\|R\/.*\)$/\1/p' "${log}" | while read -r f; do
    mkdir -p ".verify/$(dirname "${f}")"
    cp "${f}" ".verify/${f}"
  done
  git -C .verify add --all
  git -C .verify commit -q -m "a change"
else
  sha="$(git -C .verify rev-parse --short=7 HEAD)"
  sed -i "s/| (pending) \(.*\)| |$/| ${sha} \1| ${VERDICT:-Verify(): all checks pass} |/" \
    .setup/logs/index.md
  # like make verify: a failed check is a failed command
  [[ -z "${VERDICT:-}" ]]
fi
STUB
  chmod +x "${base}/bin/"*
  printf 'project <- "manFoo"\ntype <- "man"\n' > "${foo}/.setup/scripts/project.R"
  cp "${src}/inst/template/common/dot-setup/scripts/send.sh" \
    "${src}/inst/template/package/dot-setup/scripts/verify.sh" "${foo}/.setup/scripts/"
  echo "https://www.overleaf.com/project/0" > "${foo}/.setup/repo/private-overleaf.md"
  printf '# Handoff\n\n## State\n\nHIDDEN\n\n## Next\n\n- first task\n' \
    > "${foo}/.setup/ai/handoff.md"
  echo "x <- 1" > "${foo}/R/a.R"
  echo "an item" > "${foo}/.setup/todo/todo.txt"
  printf '| Date | Commit | Log | Summary | Verified |\n|---|---|---|---|---|\n' \
    > "${foo}/.setup/logs/index.md"
  git init -q --bare "${remote}/manFoo.git"
  git --git-dir="${remote}/manFoo.git" symbolic-ref HEAD refs/heads/main
  git init -q "${base}/first"
  cp -R "${foo}/." "${base}/first/"
  git -C "${base}/first" add --all
  git -C "${base}/first" commit -q -m "first"
  git -C "${base}/first" push -q "${remote}/manFoo.git" HEAD:refs/heads/main
  cd "${foo}"
}

# an edited file and handoff, a finished log, and two sessions
change() {
  echo "x <- 2" > R/a.R
  echo "- second task" >> .setup/ai/handoff.md
  printf '# log\n\nSpec: none\n\n- .setup/ai/handoff.md\n- R/a.R\n' \
    > .setup/logs/2026-01-02-topic.md
  echo "| 2026-01-02 | (pending) | 2026-01-02-topic.md | a change | |" \
    >> .setup/logs/index.md
  mkdir -p "${SESSIONS}/${foo//[^A-Za-z0-9]/-}"
  touch -d "2026-01-01" "${SESSIONS}/${foo//[^A-Za-z0-9]/-}/old.jsonl"
  touch "${SESSIONS}/${foo//[^A-Za-z0-9]/-}/new.jsonl"
}

rp() {
  bash "${work}/rProject/.setup/scripts/rp" "$@"
}
fail() {
  echo "  $*"
  return 1
}
has() {
  grep -qF -- "$2" <<< "$1" || fail "no '$2' in: $1"
}
hasnt() {
  ! grep -qF -- "$2" <<< "$1" || fail "'$2' in: $1"
}
commits() {
  git --git-dir="${remote}/manFoo.git" rev-list --count main
}
# rp wrap must stop, name the reason, and push nothing
refuses() {
  local out
  if out="$(rp wrap "${@:2}" 2>&1)"; then
    fail "wrap did not stop: ${out}"
  fi
  has "${out}" "$1"
  [[ "$(commits)" == "1" ]] || fail "wrap pushed"
}

test_start() {
  local out
  change
  mkdir -p "${foo}/R/deep"
  cd "${foo}/R/deep"
  out="$(rp start)"
  has "${out}" "## manFoo: private repository"
  has "${out}" "pending push: 2026-01-02 2026-01-02-topic.md"
  has "${out}" "  R/a.R"
  has "${out}" "- first task"
  has "${out}" "an item"
  has "${out}" "no dashboard"
  has "${out}" "image: not pinned (.sif/pull.sh)"
  mkdir -p "${foo}/.sif"
  echo "docker://ijapesigan/docs@sha256:$(printf 'a%.0s' {1..64})" > "${foo}/.sif/pull.sh"
  hasnt "$(rp start)" "image: not pinned"
  hasnt "${out}" "HIDDEN"
  hasnt "${out}" "  .setup/scripts/send.sh"
}
# the user's push from Overleaf: copied where the project did not change
test_start_o2g() {
  local out
  rp start > /dev/null
  echo "mine" > .setup/todo/todo.txt
  (
    cd "${base}/first"
    echo "x <- 9" > R/a.R
    echo "y <- 1" > R/b.R
    echo "theirs" > .setup/todo/todo.txt
    git add --all
    git commit -q -m "Update on Overleaf"
    git push -q "${remote}/manFoo.git" HEAD:refs/heads/main
  )
  out="$(rp start)"
  has "${out}" "O2G: 1 commit, 2 files"
  has "${out}" "not copied, changed here too (a send overwrites): .setup/todo/todo.txt"
  [[ "$(cat R/a.R)" == "x <- 9" && "$(cat R/b.R)" == "y <- 1" ]] ||
    fail "the user's files were not copied"
  [[ "$(cat .setup/todo/todo.txt)" == "mine" ]] || fail "a changed file was replaced"
  has "$(cat .setup/logs/index.md)" "| - | Update on Overleaf | pulled (not a send) |"
  [[ "$(cat "${work}/tmp/verify/manFoo.base")" != "$(git -C .verify rev-parse HEAD)" ]] ||
    fail "the base is not the commit before the pull"
  out="$(rp start)"
  hasnt "${out}" "O2G"
}
# the status words: waiting is not open, and needs its "Waits for" line
test_spec_status() {
  local out dir="${work}/rProject/.setup/ai/specs"
  spec() {
    printf '# Spec\n\nDate: 2026-01-01. Status: %s\n%s\n' "$2" "${3:-}" > "${dir}/$1.md"
  }
  spec a approved
  spec b draft
  spec c "done"
  spec d waiting "Waits for: CRAN, since 2026-01-02"
  spec e waiting
  spec f "approved (a note)"
  out="$(bash "${work}/rProject/.setup/scripts/spec-status.sh")"
  has "${out}" "approved a.md"
  has "${out}" "draft b.md"
  has "${out}" "INVALID e.md"
  has "${out}" "INVALID f.md"
  hasnt "${out}" "c.md"
  hasnt "${out}" "d.md"
  has "${out}" "specs open: 4; waiting: 1"
  out="$(bash "${work}/rProject/.setup/scripts/spec-status.sh" waiting)"
  has "${out}" "d.md: CRAN, since 2026-01-02"
  hasnt "${out}" "a.md"
  [[ "$(bash "${work}/rProject/.setup/scripts/spec-status.sh" count)" == "specs open: 4; waiting: 1" ]] ||
    fail "count"
}
test_conform_all() {
  local out
  mkdir -p "${work}/rProject/.library/rProject"
  # the stand-in for Conform(): the rows of ROWS
  cat > "${base}/bin/apptainer" <<'STUB'
#!/usr/bin/env bash
set -Eeuo pipefail
while [[ "$1" != "Rscript" ]]; do shift; done
printf '%b' "${ROWS}" > "$4"
printf 'rProject 9.9.9\nprojects 2\n'
STUB
  printf 'project\trule\tfile\treason\nmanB\t*\tb.R\taccepted\n' \
    > "${work}/rProject/.setup/ai/conform-exceptions.tsv"
  export ROWS='manA\tfix\tr1\ta.R\tm\nmanB\tdecide\tr2\tb.R\tm\nmanC\tdecide\tr3\tc.R\tm\n'
  out="$(RP_TODAY=2026-01-01 rp conform-all)"
  has "${out}" "rProject 9.9.9, 2 projects, 1 fix, 1 decide, 0 errors, 1 excepted; first run"
  hasnt "$(cat "${work}/tmp/conform/2026-01-01.tsv")" "manB"
  export ROWS='manA\tfix\tr1\ta.R\tm\nmanD\terror\tr4\t-\tm\n'
  out="$(RP_TODAY=2026-02-01 rp conform-all)"
  has "${out}" "+ manD"
  has "${out}" "- manC"
  hasnt "${out}" "manA"
  has "${out}" "1 fix, 0 decide, 1 errors, 0 excepted; new 1, gone 1 since 2026-01-01"
  out="$(IMAGE="${base}/none.sif" rp conform-all 2>&1)" && fail "no image passed"
  has "${out}" "no image"
}
# rp tmp-clean: the list (kept: named, an OWNER file, recent), then the pack
test_tmp_clean() {
  local out list
  mkdir -p "${work}/tmp/2025-12-01-old/sub" "${work}/tmp/2026-01-01-new" \
    "${work}/tmp/undated" "${work}/tmp/named" "${work}/tmp/owned" "${work}/tmp/passed"
  echo "a" > "${work}/tmp/2025-12-01-old/sub/a.txt"
  echo "b" > "${work}/tmp/undated/b.txt"
  echo "until: 2026-02-01" > "${work}/tmp/owned/OWNER"
  echo "until: 2025-12-31" > "${work}/tmp/passed/OWNER"
  echo "- see tmp/named" >> .setup/ai/handoff.md
  out="$(RP_TODAY=2026-01-02 rp tmp-clean)"
  has "${out}" "tmp-clean: 6 folders, 11 files; pack 3 (7 files), keep 3"
  list="${work}/tmp/2026-01-02-tmp-clean.tsv"
  has "$(cat "${list}")" "$(printf '2025-12-01-old\t3\tpack')"
  has "$(cat "${list}")" "$(printf '2026-01-01-new\t1\tkeep')"
  has "$(cat "${list}")" "$(printf 'named\t1\tkeep')"
  has "$(cat "${list}")" "$(printf 'owned\t2\tkeep')"
  has "$(cat "${list}")" "$(printf 'passed\t2\tpack')"
  # BUILD=host: the pack runs here, not as a Slurm job
  out="$(BUILD=host RP_ARCHIVE="${base}/archive" \
    RP_TODAY=2026-01-02 rp tmp-clean pack "${list}")"
  has "${out}" "tmp-pack: 3 packed, 0 failed, 0 skipped"
  [[ ! -e "${work}/tmp/2025-12-01-old" && ! -e "${work}/tmp/undated" ]] ||
    fail "a packed folder is still there"
  [[ -d "${work}/tmp/named" && -d "${work}/tmp/owned" ]] || fail "a kept folder is gone"
  has "$(tar -tzf "${base}/archive"/*-tmp/2025-12-01-old.tar.gz)" "2025-12-01-old/sub/a.txt"
}
# rp start warns above 70% of the file limit
test_sif_pin() {
  local out a b sif make
  a="sha256:$(printf 'a%.0s' {1..64})"
  b="sha256:$(printf 'b%.0s' {1..64})"
  sif="${work}/sif/manfoo-aaaaaaaaaaaa.sif"
  make="${foo}/.sim/make.sh"
  unset SLURM_JOB_ID SLURM_JOB_NAME SIF SIF_DIR
  # stand-ins: an image file holds its labels; no registry is ever asked
  cat > "${base}/bin/apptainer" <<'STUB'
#!/usr/bin/env bash
set -Eeuo pipefail
case "$1" in
  inspect) cat "${@: -1}" ;;
  build)
    [[ -z "${FAIL_BUILD:-}" ]] || exit 1
    ref="${*: -1}"
    [[ ! -f "${ref}" ]] || ref="built from $(cat "${ref}")"
    echo "org.opencontainers.image.base.digest: ${ref##*@}" > "${@: -2:1}"
    ;;
  exec) echo "ran: ${*: -2} in $(basename "${@: -3:1}")" ;;
esac
STUB
  printf '#!/usr/bin/env bash\necho "curl was called" >&2\nexit 1\n' \
    > "${base}/bin/curl"
  chmod +x "${base}/bin/"*
  mkdir -p "${foo}/.sim" "${foo}/.sif"
  cp "${work}/rProject/inst/template/once/sim-make.sh" "${make}"
  : > "${foo}/Makefile"
  export PROJECT="${foo}" PUSH=0
  # no script in .sif/: the default image, with a message
  out="$(bash "${make}")"
  has "${out}" "no .sif/pull.sh or build.sh: the default image"
  has "${out}" "ran: make all in docs.sif"
  # a pull.sh with a tag stops the job, and a tag is not a pin
  echo "apptainer pull manfoo.sif docker://ijapesigan/manfoo:2026-01-01" \
    > "${foo}/.sif/pull.sh"
  out="$(bash "${make}" 2>&1)" && fail "a pull.sh with a tag passed"
  has "${out}" "rp sif-pin manFoo"
  out="$(rp sif-pin manFoo 2>&1)" && fail "sif-pin without a digest passed"
  has "${out}" "holds no digest"
  out="$(rp sif-pin manFoo ijapesigan/manfoo:latest 2>&1)" &&
    fail "sif-pin with a tag passed"
  has "${out}" "a tag is not a pin"
  # the pin; nothing is pulled
  out="$(rp sif-pin manFoo "ijapesigan/manfoo@${a}")"
  has "${out}" "ijapesigan/manfoo; pin  -> ${a}"
  has "${out}" "pull.sh rewritten; nothing pulled"
  has "${out}" "manfoo-aaaaaaaaaaaa.sif (not there yet)"
  grep -q "docker://ijapesigan/manfoo@${a}" "${foo}/.sif/pull.sh" ||
    fail "pull.sh does not hold the pin"
  [[ ! -e "${sif}" ]] || fail "sif-pin pulled"
  out="$(rp sif-pin manFoo)"
  has "${out}" "pin ${a} -> ${a}"
  has "${out}" "pull.sh unchanged"
  # a missing image file is pulled, under the digest's name
  out="$(bash "${make}" 2>&1)"
  has "${out}" "manfoo-aaaaaaaaaaaa.sif is missing or is not"
  has "${out}" "ran: make all in manfoo-aaaaaaaaaaaa.sif"
  hasnt "${out}" "curl was called"
  [[ "${foo}/.sif/manfoo.sif" -ef "${sif}" ]] || fail "no link in .sif/"
  # a matching image file is used
  out="$(bash "${make}")"
  hasnt "${out}" "is missing or is not"
  # a moved pin and a failed pull: the job stops; the other pin's file stays
  rp sif-pin manFoo "ijapesigan/manfoo@${b}" > /dev/null
  out="$(FAIL_BUILD=1 bash "${make}" 2>&1)" && fail "a failed pull passed"
  has "${out}" "Stopping."
  out="$(bash "${make}")"
  has "${out}" "ran: make all in manfoo-bbbbbbbbbbbb.sif"
  grep -q "${a}" "${sif}" || fail "the pull replaced the image of another pin"
  out="$(rp sif-pin)"
  has "${out}" "sif/manfoo-aaaaaaaaaaaa.sif"
  has "${out}" "1 image files"
  # the pinned image under its plain name: a link, no pull
  echo "org.opencontainers.image.base.digest: ${a}" > "${work}/sif/manbar.sif"
  rp sif-pin manFoo "ijapesigan/manbar@${a}" > /dev/null
  out="$(FAIL_BUILD=1 bash "${make}")"
  has "${out}" "ran: make all in manbar-aaaaaaaaaaaa.sif"
  [[ "${work}/sif/manbar-aaaaaaaaaaaa.sif" -ef "${work}/sif/manbar.sif" ]] ||
    fail "not a link to the plain name"
  # a folder of its own, kept by a later pin
  rp sif-pin manFoo "${base}/scratch/sif" > /dev/null
  out="$(bash "${make}" 2>&1)"
  has "${out}" "ran: make all in manbar-aaaaaaaaaaaa.sif"
  [[ "${foo}/.sif/manbar.sif" -ef "${base}/scratch/sif/manbar-aaaaaaaaaaaa.sif" ]] ||
    fail "the image is not in the folder pull.sh names"
  out="$(rp sif-pin manFoo "ijapesigan/manbar@${b}")"
  has "${out}" "${base}/scratch/sif/manbar-bbbbbbbbbbbb.sif (not there yet)"
  # a new pin goes to the scratch folder, where there is one
  rm "${foo}/.sif/pull.sh"
  out="$(RP_SCRATCH="${base}/scratch" rp sif-pin manFoo "ijapesigan/manbar@${a}")"
  has "${out}" "pull.sh new"
  has "${out}" "${base}/scratch/sif/manbar-aaaaaaaaaaaa.sif (there)"
  # SIF given wins; pull.sh and build.sh together stop
  out="$(SIF="${work}/sif/docs.sif" bash "${make}")"
  has "${out}" "ran: make all in docs.sif"
  sed 's/@NAME@/manfoo-plus/' \
    "${work}/rProject/inst/template/once/sif-build.sh" > "${foo}/.sif/build.sh"
  out="$(bash "${make}" 2>&1)" && fail "pull.sh and build.sh passed"
  has "${out}" "keep one"
  out="$(rp sif-pin manFoo 2>&1)" && fail "sif-pin with build.sh passed"
  # build.sh alone: built when missing or when the definition changed
  rm "${foo}/.sif/pull.sh"
  out="$(bash "${make}" 2>&1)" && fail "build.sh without a definition passed"
  has "${out}" "is missing. Stopping."
  echo "one" > "${foo}/.sif/manfoo-plus.def"
  out="$(bash "${make}")"
  has "${out}" "Image: building"
  has "${out}" "ran: make all in manfoo-plus.sif"
  out="$(bash "${make}")"
  hasnt "${out}" "Image: building"
  echo "two" > "${foo}/.sif/manfoo-plus.def"
  out="$(FAIL_BUILD=1 bash "${make}" 2>&1)" && fail "a failed build passed"
  has "${out}" "the build failed"
  grep -q "one" "${work}/sif/manfoo-plus.sif" || fail "the old image is gone"
  out="$(bash "${make}")"
  has "${out}" "Image: building"
  grep -q "two" "${work}/sif/manfoo-plus.sif" || fail "not rebuilt"
}
test_start_quota() {
  local out
  mkdir -p "${base}/scratch"
  printf '#!/usr/bin/env bash\necho "%s   315.9 ( 1%%)   821522 (82%%)"\n' \
    "${base}/scratch" > "${base}/bin/check_storage_quotas"
  chmod +x "${base}/bin/check_storage_quotas"
  out="$(RP_SCRATCH="${base}/scratch" rp start)"
  has "${out}" "is at 82% of its file limit: rp tmp-clean"
}
test_start_long() {
  local out
  seq -f '- task %g' 200 >> .setup/ai/handoff.md
  seq -f 'item %g' 200 > .setup/todo/todo.txt
  out="$(rp start)"
  [[ "$(wc -l <<< "${out}")" -le 60 ]] || fail "over 60 lines"
  has "${out}" "more lines: .setup/ai/handoff.md"
  has "${out}" "## Papers"
}
test_start_fallback() {
  local out
  mkdir "${work}/plain"
  cd "${work}/plain"
  # rProject itself has no repository here: the pull fails, the report goes on
  printf 'project <- "rProject"\ntype <- "package"\n' \
    > "${work}/rProject/.setup/scripts/project.R"
  out="$(rp start 2>&1)"
  has "${out}" "this is the report of rProject"
  refuses "no project.R here or above" topic
}
test_papers() {
  local out
  cat > "${base}/d.md" <<'DASH'
# Dashboard (generated 2026-01-01, do not edit)
## 1. What should I work on today?
| rank | project | score | next_action | why |
|---|---|---|---|---|
| 1 | manA | 82.0 | Write it | due in 99 days |
| 4 | manD | 1.0 | Fourth | - |
## Dates ahead (next 12 months, and overdue)
| date | project | kind | days |
|---|---|---|---|
| 2026-01-20 | manA | revision_due | 99 |
| 2026-02-05 | manB | deadline | 99 |
| 2026-01-05 | manC | deadline | 99 |
| 2026-06-01 | manE | deadline | 99 |
## Data gaps
DASH
  out="$(DASHBOARD="${base}/d.md" TODAY=2026-01-10 rp papers)"
  has "${out}" "9 days old"
  has "${out}" "DUE SOON: manA 2026-01-20 (10 days, revision_due)"
  has "${out}" "due: manB 2026-02-05 (26 days, deadline)"
  has "${out}" "OVERDUE: manC 2026-01-05 (-5 days, deadline)"
  has "${out}" "1. manA: Write it"
  hasnt "${out}" "99"
  hasnt "${out}" "manD"
  hasnt "${out}" "manE"
  out="$(DASHBOARD="${base}/d.md" TODAY=2026-01-04 rp papers)"
  hasnt "${out}" "WARNING"
}
test_wrap() {
  local out
  change
  echo "codex resume abc" > .setup/notes/claude.txt
  out="$(rp wrap topic 2>&1)"
  has "${out}" "sent: "
  has "${out}" "verify: Verify(): all checks pass"
  has "${out}" "Pull GitHub changes into Overleaf"
  has "${out}" "ready: /clear, then start"
  [[ "$(commits)" == "2" ]] || fail "not pushed"
  [[ "$(cat .setup/notes/claude.txt)" == "cd ${foo}
claude --resume new
claude --resume old
codex resume abc" ]] || fail "claude.txt: $(cat .setup/notes/claude.txt)"
}
# a pull rewrites no file of the clone that did not change (on NFS, a rewritten
# script that runs leaves a .nfs* file, and Send() stops), and rp removes its copy
test_wrap_clone() {
  local out
  bash .setup/scripts/verify.sh > /dev/null
  # a second name of the file: a rewritten file is a new one, under any inode
  ln .verify/R/a.R "${base}/a.R"
  change
  echo "x <- 1" > R/a.R
  out="$(rp wrap topic 2>&1)"
  has "${out}" "sent: "
  [[ .verify/R/a.R -ef "${base}/a.R" ]] ||
    fail "the pull rewrote a file that did not change"
  [[ -z "$(find "${TMPDIR}" -mindepth 1 -maxdepth 1)" ]] ||
    fail "files left in ${TMPDIR}: $(ls -A "${TMPDIR}")"
}
test_wrap_no_mirror() {
  local out
  change
  echo "none" > .setup/repo/private-overleaf.md
  out="$(rp wrap topic 2>&1)"
  hasnt "${out}" "Overleaf"
}
test_wrap_not_verified() {
  local out
  change
  if out="$(VERDICT="1 check fails" rp wrap topic 2>&1)"; then
    fail "wrap did not stop"
  fi
  has "${out}" ", but not verified"
  hasnt "${out}" "ready"
}
test_wrap_todo() {
  change
  echo "- TODO" >> .setup/logs/2026-01-02-topic.md
  refuses "has a TODO" topic
}
test_wrap_handoff() {
  change
  git -C "${base}/first" show HEAD:.setup/ai/handoff.md > .setup/ai/handoff.md
  refuses "handoff is out of date" topic
  seq 2000 > .setup/ai/handoff.md
  refuses "the limit is 3072" topic
}
test_wrap_topic() {
  change
  refuses "no log for other" other
  refuses "usage" "../topic"
  refuses "usage" topic --other
}
# nothing to send: claude.txt only
test_wrap_no_topic() {
  local out
  change
  out="$(rp wrap)"
  has "${out}" "no topic: nothing was sent"
  has "$(cat .setup/notes/claude.txt)" "claude --resume new"
  [[ "$(commits)" == "1" ]] || fail "wrap without a topic pushed"
}
test_wrap_review() {
  local out
  change
  sed -i 's/"man"/"review"/' .setup/scripts/project.R
  out="$(rp wrap)"
  has "${out}" "local only"
  has "$(cat .setup/notes/claude.txt)" "claude --resume new"
  [[ "$(commits)" == "1" ]] || fail "a review was pushed"
}

# release-run.sh with a stand-in make.sh: the four results, no Slurm
test_release_run() {
  local run="${work}/rProject/.setup/scripts/release-run.sh"
  local copy="${base}/copy" out="${base}/make.out" res
  local id=(-c user.name=test -c user.email=test@example.com)
  mkdir -p "${copy}/.sim"
  git -C "${copy}" init -q
  cat > "${copy}/.sim/make.sh" << 'EOF'
#!/usr/bin/env bash
set -e
cd "${PROJECT}"
case "${MODE}" in
  release)
    [[ "${PUSH}" == "0" ]] && exit 0
    echo "built" >> file
    git add --all
    git -c user.name=test -c user.email=test@example.com commit -q -m "Automated build."
    git -c user.name=test -c user.email=test@example.com tag -a v0.0.1 -m v0.0.1
    ;;
  image)
    # --file: a make.sh that reads the pin
    echo "image ${SIF:-pinned}"
    exit 0
    ;;
  same)
    echo "nothing to commit, working tree clean"
    echo "make: *** [Makefile:297: auto] Error 1"
    exit 2
    ;;
  *)
    echo "nothing to commit in this message"
    echo "make: *** [Makefile:10: build] Error 1"
    exit 2
    ;;
esac
EOF
  git -C "${copy}" add --all
  git -C "${copy}" "${id[@]}" commit -q -m "first"
  export BUILD=host
  res="$(PUSH=0 MODE=release bash "${run}" "${copy}" "${work}/sif/docs.sif" "${out}")"
  [[ "${res}" == "built" ]] || fail "PUSH=0: ${res}"
  res="$(MODE=release bash "${run}" "${copy}" "${work}/sif/docs.sif" "${out}")"
  [[ "${res}" == "pushed $(git -C "${copy}" rev-parse HEAD) v0.0.1" ]] || fail "release: ${res}"
  res="$(MODE=same bash "${run}" "${copy}" "${work}/sif/docs.sif" "${out}")"
  [[ "${res}" == "skipped" ]] || fail "nothing to commit: ${res}"
  res="$(MODE=broken bash "${run}" "${copy}" "${work}/sif/docs.sif" "${out}")" &&
    fail "a failed build passed"
  [[ "${res}" == "failed build" ]] || fail "failed build: ${res}"
  # a pinned copy is built with its pinned image: SIF is not passed
  PUSH=0 MODE=image bash "${run}" "${copy}" "${work}/sif/docs.sif" "${out}" > /dev/null
  grep -q "image ${work}/sif/docs.sif" "${out}" || fail "not pinned: $(cat "${out}")"
  mkdir -p "${copy}/.sif"
  echo "docker://ijapesigan/docs@sha256:$(printf 'a%.0s' {1..64})" > "${copy}/.sif/pull.sh"
  PUSH=0 MODE=image SIF=/other.sif bash "${run}" "${copy}" "${work}/sif/docs.sif" "${out}" > /dev/null
  grep -q "image pinned" "${out}" || fail "pinned: $(cat "${out}")"
  rm -r "${copy}/.sif"
  res="$(bash "${run}" "${copy}" "${base}/none.sif" "${out}")" && fail "no image passed"
  [[ "${res}" == "failed -" ]] || fail "no image: ${res}"
}

tests=()
while read -r _ _ name; do
  [[ "${name}" != test_* ]] || tests+=("${name}")
done < <(declare -F)
pids=()
for name in "${tests[@]}"; do
  (
    setup "${name}"
    "${name}"
  ) > "${top}/${name}.out" 2>&1 &
  pids+=("$!")
done
failed=0
for i in "${!tests[@]}"; do
  if wait "${pids[${i}]}"; then
    echo "ok   ${tests[${i}]}"
  else
    failed=$((failed + 1))
    echo "FAIL ${tests[${i}]}"
    tail -n 15 "${top}/${tests[${i}]}.out"
  fi
done
echo "rp test: ${#tests[@]} tests, ${failed} failed"
[[ ${failed} -eq 0 ]]
