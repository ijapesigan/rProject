#!/usr/bin/env bash
# Tests of rp start, rp papers, rp wrap, rp conform-all, rp tmp-clean, rp data, rp sif-pin, rp audit,
# rp pack and rp unpack, rp mirror (one project and all) and the mirror step of send.sh and share.sh,
# gh_as (gh-as.sh), the workflow start of pub.sh and the rerun of build-docs.sh,
# the copy of a file behind an earlier push, the files of a type, the restore of a missing file,
# and the merge of index.md (verify.sh),
# free_files_check, the cleanup of build-rproject.sh, the in-use check and the images job of build-docs.sh,
# the mover and the split of a simulation (sim-move.sh, sim-move-job.sh, sim-split.sh)
# (with the image block, the job block, and CLEAN_DATA=1 of .sim/make.sh), and release-run.sh on throwaway projects with local
# git remotes: nothing reaches GitHub, and make is replaced by a stand-in.
# The cases run at the same time, each in its own folder, at most RP_TEST_JOBS at once.
# Usage: bash .setup/scripts/rp test
#   RP_TEST_JOBS  the number of cases that run at once (default 8)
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
# a push of the user that an earlier pull brought in without copying it
# (a verify.sh without the copy step): .verify is already at the commit
earlier_push() {
  (
    cd "${base}/first"
    echo "old" > README.md
    echo "y <- 1" > R/b.R
    git add --all
    git commit -q -m "Before"
    echo "x <- 9" > R/a.R
    echo "y <- 2" > R/b.R
    echo "new" > README.md
    echo "new" > .setup/scripts/send.sh
    git add --all
    git commit -q -m "Update on Overleaf"
    git push -q "${remote}/manFoo.git" HEAD:refs/heads/main
  )
  echo "old" > README.md
  echo "y <- 1" > R/b.R
  git clone -q "${remote}/manFoo.git" .verify
}
# a file behind an earlier push is copied and counted, with no new commit
test_verify_behind() {
  local out
  earlier_push
  out="$(bash .setup/scripts/verify.sh)"
  has "${out}" "O2G: 0 commits, 2 files (2 behind an earlier push)"
  hasnt "${out}" "not copied"
  [[ "$(cat R/a.R)" == "x <- 9" && "$(cat R/b.R)" == "y <- 2" ]] ||
    fail "the files behind were not copied"
  has "$(cat .setup/logs/index.md)" "| - | Update on Overleaf | pulled (not a send) |"
  has "$(cat "${work}/tmp/"*-verify.log)" "behind R/a.R ("
  hasnt "$(bash .setup/scripts/verify.sh)" "O2G"
}
# a file changed here (no earlier version of it), and one that the log of a
# pending push names, are not copied
test_verify_behind_changed() {
  local out
  earlier_push
  echo "x <- 5" > R/a.R
  printf '# log\n\n- R/b.R\n' > .setup/logs/2026-01-02-topic.md
  echo "| 2026-01-02 | (pending) | 2026-01-02-topic.md | a change | |" \
    >> .setup/logs/index.md
  out="$(bash .setup/scripts/verify.sh)"
  hasnt "${out}" "behind"
  has "${out}" "O2G: not copied, changed here too (a send overwrites): R/b.R"
  hasnt "${out}" "R/a.R"
  [[ "$(cat R/a.R)" == "x <- 5" && "$(cat R/b.R)" == "y <- 1" ]] ||
    fail "a file changed here was replaced"
  hasnt "$(cat .setup/logs/index.md)" "Update on Overleaf"
}
# a generated file, a script make writes, and a file deleted here are left
test_verify_behind_skipped() {
  local out mine
  earlier_push
  rm R/a.R R/b.R
  mine="$(cat .setup/scripts/send.sh)"
  out="$(bash .setup/scripts/verify.sh)"
  hasnt "${out}" "O2G"
  [[ "$(cat README.md)" == "old" ]] || fail "a generated file was copied"
  [[ "$(cat .setup/scripts/send.sh)" == "${mine}" ]] || fail "a script was copied"
  [[ ! -e R/a.R && ! -e R/b.R ]] || fail "a file deleted here was restored"
}
# the user's to-do list replaces the placeholder of AI(), and only that
test_verify_todo() {
  local out
  echo "TODO" > .setup/todo/todo.txt
  git clone -q "${remote}/manFoo.git" .verify
  out="$(bash .setup/scripts/verify.sh)"
  has "${out}" "O2G: 0 commits, 1 file (1 to-do list)"
  [[ "$(cat .setup/todo/todo.txt)" == "an item" ]] || fail "the list was not copied"
  has "$(cat "${work}/tmp/"*-verify.log)" "placeholder .setup/todo/todo.txt"
  hasnt "$(bash .setup/scripts/verify.sh)" "O2G"
  echo "mine" > .setup/todo/todo.txt
  hasnt "$(bash .setup/scripts/verify.sh)" "to-do list"
  [[ "$(cat .setup/todo/todo.txt)" == "mine" ]] || fail "a list written here was replaced"
}
# the lock is compared and sent: one behind an earlier push is copied
test_verify_lock() {
  local out
  (
    cd "${base}/first"
    echo "rproject: 1" > .setup/scripts/rproject.lock
    git add --all
    git commit -q -m "Before"
    echo "rproject: 2" > .setup/scripts/rproject.lock
    git add --all
    git commit -q -m "Update on Overleaf"
    git push -q "${remote}/manFoo.git" HEAD:refs/heads/main
  )
  echo "rproject: 1" > .setup/scripts/rproject.lock
  git clone -q "${remote}/manFoo.git" .verify
  out="$(bash .setup/scripts/verify.sh)"
  has "${out}" "O2G: 0 commits, 1 file (1 behind an earlier push)"
  [[ "$(cat .setup/scripts/rproject.lock)" == "rproject: 2" ]] || fail "the lock was not copied"
}
# a file behind an earlier push that is template output for the type docker
# only (the set column of rProject's manifest); $1: the type of the project
readme_push() {
  printf 'project <- "manFoo"\ntype <- "%s"\n' "$1" > .setup/scripts/project.R
  export RPROJECT="${work}/rProject"
  (
    cd "${base}/first"
    mkdir -p .setup/readme
    echo "old" > .setup/readme/README.Rmd
    git add --all
    git commit -q -m "Before"
    echo "new" > .setup/readme/README.Rmd
    git add --all
    git commit -q -m "Update on Overleaf"
    git push -q "${remote}/manFoo.git" HEAD:refs/heads/main
  )
  mkdir -p .setup/readme
  echo "old" > .setup/readme/README.Rmd
  git clone -q "${remote}/manFoo.git" .verify
}
# README.Rmd is the user's own source in a package: copied like any file
test_verify_type_package() {
  local out
  readme_push cran
  out="$(bash .setup/scripts/verify.sh)"
  has "${out}" "O2G: 0 commits, 1 file (1 behind an earlier push)"
  [[ "$(cat .setup/readme/README.Rmd)" == "new" ]] ||
    fail "the README.Rmd of a package was not copied"
  has "$(cat "${work}/tmp/"*-verify.log)" "behind .setup/readme/README.Rmd ("
}
# README.Rmd is template output in a docker project: make writes it, so it is
# left; a type that is not known takes every row of the manifest, as before
test_verify_type_docker() {
  local out
  readme_push docker
  out="$(bash .setup/scripts/verify.sh)"
  hasnt "${out}" "O2G"
  [[ "$(cat .setup/readme/README.Rmd)" == "old" ]] ||
    fail "the README.Rmd of a docker project was copied"
  printf 'project <- "manFoo"\ntype <- "other"\n' > .setup/scripts/project.R
  out="$(bash .setup/scripts/verify.sh)"
  hasnt "${out}" "O2G"
  [[ "$(cat .setup/readme/README.Rmd)" == "old" ]] ||
    fail "README.Rmd was copied for a type that is not known"
}
# a push of the user (a new file), then two sends made on another machine
# (each with its log, its row in index.md, and a new file; the second fills
# in the row of the first and changes R/a.R)
sends_elsewhere() {
  (
    cd "${base}/first"
    row() {
      awk -v row="$1" '{ print } /^\|---/ { print row }' .setup/logs/index.md > index.tmp
      mv index.tmp .setup/logs/index.md
    }
    echo "u <- 1" > R/e.R
    git add --all
    git commit -q -m "Update on Overleaf"
    echo "z <- 1" > R/c.R
    printf '# log\n\n- R/c.R\n' > .setup/logs/2026-01-03-there.md
    row "| 2026-01-03 | (pending) | 2026-01-03-there.md | sent there | |"
    git add --all
    git commit -q -m "sent there" -m "Log: .setup/logs/2026-01-03-there.md"
    echo "w <- 1" > R/d.R
    echo "x <- 9" > R/a.R
    printf '# log\n\n- R/a.R\n- R/d.R\n' > .setup/logs/2026-01-04-again.md
    sed -i "s/| (pending) \(.*\)| |$/| $(git rev-parse --short=7 HEAD) \1| checked |/" \
      .setup/logs/index.md
    row "| 2026-01-04 | (pending) | 2026-01-04-again.md | sent again | |"
    git add --all
    git commit -q -m "sent again" -m "Log: .setup/logs/2026-01-04-again.md"
    git push -q "${remote}/manFoo.git" HEAD:refs/heads/main
  )
}
# the folder is behind sends made elsewhere, and .verify is not: the files
# the sends added are restored, once; a file a commit that is not a send
# added, and a restored file that is deleted here afterwards, are not
test_verify_restore() {
  local out
  sends_elsewhere
  git clone -q "${remote}/manFoo.git" .verify
  out="$(bash .setup/scripts/verify.sh)"
  has "${out}" "O2G: 0 commits, 6 files (2 behind an earlier push, 4 restored)"
  hasnt "${out}" "not copied"
  [[ "$(cat R/c.R)" == "z <- 1" && "$(cat R/d.R)" == "w <- 1" ]] ||
    fail "the files of the sends were not restored"
  [[ -f .setup/logs/2026-01-03-there.md && -f .setup/logs/2026-01-04-again.md ]] ||
    fail "the logs of the sends were not restored"
  [[ "$(cat R/a.R)" == "x <- 9" ]] || fail "the file behind was not copied"
  [[ ! -e R/e.R ]] || fail "a file that no send added was restored"
  cmp -s .setup/logs/index.md .verify/.setup/logs/index.md ||
    fail "index.md behind is not the pushed one"
  has "$(cat "${work}/tmp/"*-verify.log)" "restored R/c.R ("
  hasnt "$(bash .setup/scripts/verify.sh)" "O2G"
  rm R/c.R R/d.R
  hasnt "$(bash .setup/scripts/verify.sh)" "O2G"
  [[ ! -e R/c.R && ! -e R/d.R ]] || fail "a file deleted here was restored"
}
# the same with work of its own in the folder: a file changed here stays, a
# missing file that the log of a pending push names is not restored, and the
# rows of the sends are merged into index.md under the pending row
test_verify_restore_changed() {
  local out rows
  change
  echo "- R/d.R" >> .setup/logs/2026-01-02-topic.md
  sends_elsewhere
  git clone -q "${remote}/manFoo.git" .verify
  out="$(bash .setup/scripts/verify.sh)"
  has "${out}" "O2G: 0 commits, 3 files (3 restored, 2 rows of index.md)"
  [[ "$(cat R/a.R)" == "x <- 2" ]] || fail "a file changed here was replaced"
  [[ "$(cat R/c.R)" == "z <- 1" ]] || fail "the file of a send was not restored"
  [[ ! -e R/d.R ]] || fail "a file that a pending log names was restored"
  rows="$(cat .setup/logs/index.md)"
  has "${rows}" "| 2026-01-02 | (pending) | 2026-01-02-topic.md | a change | |"
  has "${rows}" "| 2026-01-03-there.md | sent there | checked |"
  has "${rows}" "| 2026-01-04-again.md | sent again | pulled (a send from elsewhere) |"
  [[ "$(grep -c '(pending)' <<< "${rows}")" == "1" ]] ||
    fail "a row pending elsewhere is pending here"
  [[ "$(wc -l <<< "${rows}")" == "5" ]] || fail "index.md has not 5 lines: ${rows}"
  hasnt "$(bash .setup/scripts/verify.sh)" "O2G"
  [[ "$(cat .setup/logs/index.md)" == "${rows}" ]] || fail "index.md changed again"
}
# a pull brings the sends in: index.md, changed here too, is merged and not
# named (the pending row stays, the pushed rows keep their order); a file
# changed on both sides stays and is named
test_verify_index_merge() {
  local out rows
  bash .setup/scripts/verify.sh > /dev/null
  change
  sends_elsewhere
  out="$(bash .setup/scripts/verify.sh)"
  has "${out}" "O2G: 3 commits, 5 files (2 rows of index.md)"
  has "${out}" "O2G: not copied, changed here too (a send overwrites): R/a.R"
  hasnt "${out}" ".setup/logs/index.md"
  [[ "$(cat R/a.R)" == "x <- 2" ]] || fail "a file changed on both sides was replaced"
  [[ "$(cat R/c.R)" == "z <- 1" && "$(cat R/d.R)" == "w <- 1" && -f R/e.R ]] ||
    fail "the new files were not copied"
  rows="$(cat .setup/logs/index.md)"
  has "${rows}" "| 2026-01-02 | (pending) | 2026-01-02-topic.md | a change | |"
  has "${rows}" "| - | Update on Overleaf | pulled (not a send) |"
  [[ "$(grep -c '(pending)' <<< "${rows}")" == "1" ]] ||
    fail "a row pending elsewhere is pending here"
  [[ "$(grep -n 'sent again' <<< "${rows}" | cut -d: -f1)" -lt \
  "$(grep -n 'sent there' <<< "${rows}" | cut -d: -f1)" ]] ||
    fail "the merged rows are not newest first: ${rows}"
  hasnt "$(bash .setup/scripts/verify.sh)" "O2G"
  # the next send made elsewhere has the row with its result: it replaces the
  # row written here for that commit, and nothing else changes
  (
    cd "${base}/first"
    sed -i "s/| (pending) \(.*\)| |$/| $(git rev-parse --short=7 HEAD) \1| checked |/" \
      .setup/logs/index.md
    git add --all
    git commit -q -m "records" -m "Log: .setup/logs/2026-01-04-again.md"
    git push -q "${remote}/manFoo.git" HEAD:refs/heads/main
  )
  out="$(bash .setup/scripts/verify.sh)"
  has "${out}" "O2G: 1 commit, 0 files"
  hasnt "${out}" "not copied"
  rows="$(cat .setup/logs/index.md)"
  has "${rows}" "| 2026-01-04-again.md | sent again | checked |"
  hasnt "${rows}" "a send from elsewhere"
  has "${rows}" "| 2026-01-02 | (pending) | 2026-01-02-topic.md | a change | |"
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
# old records for rp pack, sent: three closed specs (two months), an open and
# a waiting one, a new one, a file with no date; a log, one with a pending
# push, one with a TODO, a new one
pack_records() {
  local name
  spec() {
    printf '# Spec\n\nDate: %s. Status: %s\n\n%s\n' "${1:0:10}" "$2" "$1" \
      > ".setup/ai/specs/$1.md"
  }
  log() {
    printf '# log\n\n| Commit | Date | Result |\n|---|---|---|\n| %s | | |\n\n%s\n' \
      "$2" "${3:-$1}" > ".setup/logs/$1.md"
  }
  bash .setup/scripts/verify.sh > /dev/null
  mkdir -p .setup/ai/specs
  spec 2025-11-01-a "done"
  spec 2025-11-02-b dropped
  spec 2025-12-01-c shelved
  spec 2025-11-03-open approved
  spec 2025-11-04-wait waiting
  spec 2025-11-08-edited "done"
  spec 2026-01-01-new "done"
  echo "# Plan" > .setup/ai/specs/plan.md
  log 2025-11-01-a abc1234
  log 2025-11-05-pending "(pending)"
  log 2025-11-06-todo abc1234 "- TODO"
  log 2026-01-01-new abc1234
  for name in .setup/ai/specs/*.md .setup/logs/20*.md; do
    mkdir -p ".verify/$(dirname "${name}")"
    cp "${name}" ".verify/${name}"
  done
  git -C .verify add --all --force
  git -C .verify commit -q -m "old records"
  git -C .verify push -q origin HEAD:refs/heads/main
}
# rp pack: the closed specs and the finished logs before the cut-off go into
# one archive a month, with an index; an open spec, a pending log, a log with
# a TODO, and a file that is not sent or differs from .verify stay; --dry-run
# changes nothing; the same files give the same bytes; a month gets a member
# more; a file with other content than its packed copy stops the command; rp
# unpack prints a packed file
test_pack() {
  local out sum status specs=".setup/ai/specs" logs=".setup/logs"
  pack_records
  # not sent, and changed since the send
  log 2025-11-07-unsent abc1234
  echo "edited" >> "${specs}/2025-11-08-edited.md"
  out="$(RP_TODAY=2026-01-10 rp pack --dry-run)"
  has "${out}" "pack: would pack 1 logs, 3 specs into 3 archives; 6 kept (open or pending); 0.00 MB freed"
  [[ ! -e "${specs}/archive" && ! -e "${logs}/archive" && -f "${specs}/2025-11-01-a.md" ]] ||
    fail "--dry-run changed the project"
  out="$(RP_TODAY=2026-01-10 rp pack)"
  has "${out}" "pack: 1 logs, 3 specs into 3 archives; 6 kept (open or pending); 0.00 MB freed"
  has "${out}" "details: ${work}/tmp/2026-01-10-pack-manFoo.log"
  has "$(cat "${work}/tmp/2026-01-10-pack-manFoo.log")" \
    "keep ${specs}/2025-11-08-edited.md: not sent (differs from .verify)"
  has "$(cat "${work}/tmp/2026-01-10-pack-manFoo.log")" \
    "keep ${logs}/2025-11-07-unsent.md: not sent (.verify does not track it)"
  # shellcheck disable=SC2012
  [[ "$(ls "${specs}" | tr '\n' ' ')" == "2025-11-03-open.md 2025-11-04-wait.md 2025-11-08-edited.md 2026-01-01-new.md archive plan.md " ]] ||
    fail "specs: $(ls "${specs}")"
  # shellcheck disable=SC2012
  [[ "$(ls "${logs}" | tr '\n' ' ')" == "2025-11-05-pending.md 2025-11-06-todo.md 2025-11-07-unsent.md 2026-01-01-new.md archive index.md " ]] ||
    fail "logs: $(ls "${logs}")"
  # shellcheck disable=SC2012
  [[ "$(ls "${specs}/archive" | tr '\n' ' ')" == "2025-11.tar.gz 2025-12.tar.gz index.tsv " ]] ||
    fail "archives: $(ls "${specs}/archive")"
  [[ "$(tar -tzf "${specs}/archive/2025-11.tar.gz" | tr '\n' ' ')" == "2025-11-01-a.md 2025-11-02-b.md " ]] ||
    fail "members: $(tar -tzf "${specs}/archive/2025-11.tar.gz")"
  has "$(cat "${specs}/archive/index.tsv")" "$(printf 'file\tmonth\tsha256\tbytes\tstatus')"
  has "$(cat "${specs}/archive/index.tsv")" "$(printf '2025-11-02-b.md\t2025-11\t%s\t56\tdropped' \
    "$(sha256sum < ".verify/${specs}/2025-11-02-b.md" | cut -d ' ' -f 1)")"
  has "$(cat "${logs}/archive/index.tsv")" "$(printf '2025-11-01-a.md\t2025-11\t')"
  # rp unpack: a packed file, byte for byte; a name of a log and a spec
  rp unpack 2025-12-01-c.md | cmp -s - ".verify/${specs}/2025-12-01-c.md" ||
    fail "unpack differs"
  rp unpack "${logs}/2025-11-01-a.md" | cmp -s - ".verify/${logs}/2025-11-01-a.md" ||
    fail "unpack of a log differs"
  rp pack --show specs/2025-11-01-a.md | cmp -s - ".verify/${specs}/2025-11-01-a.md" ||
    fail "--show differs"
  has "$(rp unpack plan.md)" "# Plan"
  out="$(rp unpack 2025-11-01-a.md 2>&1)" && fail "unpack chose between a log and a spec"
  has "${out}" "is a log and a spec"
  out="$(rp unpack none.md 2>&1)" && fail "unpack printed a file that is not there"
  has "${out}" "no none.md"
  # nothing more to pack, and the archives stay as they are
  sum="$(cat "${specs}"/archive/* "${logs}"/archive/* | sha256sum)"
  out="$(RP_TODAY=2026-01-10 rp pack)"
  has "${out}" "pack: 0 logs, 0 specs into 0 archives; 6 kept"
  [[ "$(cat "${specs}"/archive/* "${logs}"/archive/* | sha256sum)" == "${sum}" ]] ||
    fail "a run with nothing to pack changed an archive"
  # the same files, packed again from nothing: the same bytes
  rm -r "${specs}/archive" "${logs}/archive"
  cp ".verify/${specs}"/2025-11-0[12]-*.md ".verify/${specs}/2025-12-01-c.md" "${specs}/"
  cp ".verify/${logs}/2025-11-01-a.md" "${logs}/"
  touch "${specs}/2025-11-01-a.md"
  RP_TODAY=2026-01-10 rp pack > /dev/null
  [[ "$(cat "${specs}"/archive/* "${logs}"/archive/* | sha256sum)" == "${sum}" ]] ||
    fail "the same files gave other bytes"
  # --days: an earlier cut-off
  cp ".verify/${logs}/2025-11-01-a.md" "${logs}/"
  has "$(RP_TODAY=2026-01-10 rp pack --days 400)" "pack: 0 logs, 0 specs into 0 archives; 0 kept"
  # the same content as the packed copy: only the plain file goes
  RP_TODAY=2026-01-10 rp pack > /dev/null
  [[ ! -e "${logs}/2025-11-01-a.md" ]] || fail "a packed file stayed"
  [[ "$(cat "${specs}"/archive/* "${logs}"/archive/* | sha256sum)" == "${sum}" ]] ||
    fail "a file that was packed already changed an archive"
  # a spec that is closed later joins its month
  sed -i '3s/approved/done/' "${specs}/2025-11-03-open.md"
  cp "${specs}/2025-11-03-open.md" ".verify/${specs}/"
  git -C .verify commit -q -a -m "closed"
  out="$(RP_TODAY=2026-01-10 rp pack)"
  has "${out}" "pack: 0 logs, 1 specs into 1 archives; 5 kept"
  [[ "$(tar -tzf "${specs}/archive/2025-11.tar.gz" | tr '\n' ' ')" == "2025-11-01-a.md 2025-11-02-b.md 2025-11-03-open.md " ]] ||
    fail "members: $(tar -tzf "${specs}/archive/2025-11.tar.gz")"
  rp unpack specs/2025-11-01-a.md | cmp -s - ".verify/${specs}/2025-11-01-a.md" ||
    fail "an old member changed"
  [[ "$(wc -l < "${specs}/archive/index.tsv")" == "5" ]] || fail "index rows"
  # other content than the packed copy: stops, and changes nothing
  sum="$(cat "${specs}"/archive/* | sha256sum)"
  spec 2025-11-02-b "done"
  spec 2025-11-09-late "done"
  cp "${specs}/2025-11-02-b.md" "${specs}/2025-11-09-late.md" ".verify/${specs}/"
  git -C .verify add --all --force
  git -C .verify commit -q -m "another b"
  status=0
  out="$(RP_TODAY=2026-01-10 rp pack 2>&1)" || status=$?
  [[ ${status} -eq 3 ]] || fail "pack replaced a packed file, or its status is ${status}"
  has "${out}" "${specs}/2025-11-02-b.md is in archive/2025-11.tar.gz with other content"
  [[ -f "${specs}/2025-11-02-b.md" && -f "${specs}/2025-11-09-late.md" ]] ||
    fail "a file was removed"
  [[ "$(cat "${specs}"/archive/* | sha256sum)" == "${sum}" ]] ||
    fail "the stop changed an archive"
  [[ -z "$(find "${TMPDIR}" -mindepth 1 -maxdepth 1)" ]] ||
    fail "files left in ${TMPDIR}: $(ls -A "${TMPDIR}")"
  # no clone, no pack
  rm -rf .verify
  out="$(rp pack 2>&1)" && fail "pack ran without .verify"
  has "${out}" "no .verify"
}
# rp wrap packs before its send, refreshes the list of the log, and sends the
# archives and the deletions; a fix-up and RP_PACK=0 do not pack
test_wrap_pack() {
  local out
  pack_records
  cat > "${base}/bin/apptainer" <<'STUB'
#!/usr/bin/env bash
set -Eeuo pipefail
while [[ "$1" != "make" ]]; do shift; done
log="$(ls .setup/logs/*-topic.md)"
if [[ "$2" == "log" ]]; then
  # like make log UPDATE=TRUE: the new files, and those that are gone
  ls .setup/logs/archive/* .setup/ai/specs/archive/* | sed 's/^/- /' >> "${log}"
  git -C .verify ls-files .setup | while read -r f; do
    [[ -e "${f}" ]] || echo "- Delete: ${f}"
  done >> "${log}"
elif [[ "$2" == "send" ]]; then
  sed -n 's/^- \(\.setup.*\|R\/.*\)$/\1/p' "${log}" | while read -r f; do
    mkdir -p ".verify/$(dirname "${f}")"
    cp "${f}" ".verify/${f}"
  done
  sed -n 's/^- Delete: //p' "${log}" | while read -r f; do
    rm -f ".verify/${f}"
  done
  git -C .verify add --all --force
  git -C .verify commit -q -m "a change"
else
  sha="$(git -C .verify rev-parse --short=7 HEAD)"
  sed -i "s/| (pending) \(.*\)| |$/| ${sha} \1| Verify(): all checks pass |/" \
    .setup/logs/index.md
fi
STUB
  change
  out="$(RP_PACK=0 RP_TODAY=2026-01-10 rp wrap topic 2>&1)"
  hasnt "${out}" "pack:"
  [[ -f .setup/ai/specs/2025-11-01-a.md ]] || fail "RP_PACK=0 packed"
  echo "x <- 3" > R/a.R
  echo "- third task" >> .setup/ai/handoff.md
  echo "| 2026-01-02 | (pending) | 2026-01-02-topic.md | more | |" \
    >> .setup/logs/index.md
  out="$(RP_TODAY=2026-01-10 rp wrap topic 2>&1)"
  has "${out}" "pack: 1 logs, 4 specs into 3 archives; 4 kept (open or pending)"
  has "${out}" "sent: "
  has "${out}" "verify: Verify(): all checks pass"
  [[ -f .verify/.setup/ai/specs/archive/2025-11.tar.gz &&
    -f .verify/.setup/logs/archive/index.tsv ]] || fail "the archives were not sent"
  [[ ! -e .verify/.setup/ai/specs/2025-11-01-a.md &&
    ! -e .verify/.setup/logs/2025-11-01-a.md ]] || fail "a packed file is still in .verify"
  [[ -f .verify/.setup/ai/specs/2025-11-03-open.md ]] || fail "an open spec was removed"
  [[ "$(commits)" == "4" ]] || fail "not pushed: $(commits)"
  # a file with other content than its packed copy: named, and the send goes on
  spec 2025-11-01-a "done"
  echo "other" >> .setup/ai/specs/2025-11-01-a.md
  cp .setup/ai/specs/2025-11-01-a.md .verify/.setup/ai/specs/
  git -C .verify add --all --force
  git -C .verify commit -q -m "a again"
  git -C .verify push -q origin HEAD:refs/heads/main
  echo "x <- 4" > R/a.R
  echo "- fourth task" >> .setup/ai/handoff.md
  echo "| 2026-01-02 | (pending) | 2026-01-02-topic.md | more | |" \
    >> .setup/logs/index.md
  out="$(RP_TODAY=2026-01-10 rp wrap topic 2>&1)"
  has "${out}" "2025-11-01-a.md is in archive/2025-11.tar.gz with other content"
  has "${out}" "sent: "
  [[ -f .setup/ai/specs/2025-11-01-a.md ]] || fail "the file was removed"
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
# .sim/make.sh: the block "This job:", CLEAN_DATA=1 (results/ and *.Rds go; not-run/ and a
# .gitignore stay; the removed files that are not written again are named), a publish upgrades
test_make_job() {
  local out stage make list
  make="${foo}/.sim/make.sh"
  stage="${foo}/.setup/data-analysis"
  unset SLURM_JOB_ID SLURM_JOB_NAME SIF SIF_DIR
  # make all writes one of the results again; the first step prints the version
  cat > "${base}/bin/apptainer" <<'STUB'
#!/usr/bin/env bash
echo "ran: ${*: -2}"
case "${*: -1}" in
  all) [[ ! -d .setup/data-analysis/results ]] || touch .setup/data-analysis/results/table.txt ;;
  project) echo "rProject 0.0.1 (unchanged)" ;;
  upgrade) echo "rProject 0.0.1 -> 0.0.2 (abcdef1)" ;;
  release) [[ -z "${FAIL_RELEASE:-}" ]] || exit 3 ;;
esac
STUB
  mkdir -p "${foo}/.sim" "${stage}/results/sub" "${stage}/not-run/results" \
    "${stage}/models/not-run"
  cp "${work}/rProject/inst/template/once/sim-make.sh" "${make}"
  : > "${foo}/Makefile"
  touch "${stage}/a.R" "${stage}/old.Rds" "${stage}/input.csv" \
    "${stage}/results/.gitignore" "${stage}/results/table.txt" \
    "${stage}/results/sub/fit.Rds" "${stage}/not-run/b.R" \
    "${stage}/not-run/fit.Rds" "${stage}/not-run/results/table.txt" \
    "${stage}/models/not-run/fit.Rds"
  export PROJECT="${foo}"
  # a plain PUSH=0 build: everything is kept, nothing is upgraded
  out="$(PUSH=0 bash "${make}")"
  has "${out}" "built over the last build (CLEAN=0)"
  has "${out}" "KEPT: no model is fitted again (CLEAN_DATA=0)"
  has "${out}" "not touched (PUSH=0)"
  has "${out}" "For new results from the data: CLEAN=1 CLEAN_DATA=1"
  has "${out}" "ran: make project"
  hasnt "${out}" "ran: make upgrade"
  [[ "$(tail -n 2 <<< "${out}")" == $'rProject 0.0.1 (unchanged)\ndone' ]] ||
    fail "the last lines are not the version and done: ${out}"
  [[ -e "${stage}/old.Rds" ]] || fail "a result is gone without CLEAN_DATA=1"
  # CLEAN=1: the results stay, and the block says so
  out="$(PUSH=0 CLEAN=1 bash "${make}")"
  has "${out}" "rebuilt from the start (CLEAN=1)"
  has "${out}" "KEPT: no model is fitted again (CLEAN_DATA=0)"
  [[ -e "${stage}/old.Rds" ]] || fail "CLEAN=1 removed a result"
  # CLEAN_DATA=1
  out="$(PUSH=0 CLEAN_DATA=1 bash "${make}")"
  has "${out}" "REMOVED: every data script runs again (CLEAN_DATA=1)"
  hasnt "${out}" "For new results from the data"
  has "${out}" "CLEAN_DATA=1: removed 3 files"
  has "${out}" "ran: make all"
  [[ ! -e "${stage}/old.Rds" && ! -e "${stage}/results/sub/fit.Rds" ]] ||
    fail "a generated file is still there"
  [[ -e "${stage}/a.R" && -e "${stage}/input.csv" &&
    -e "${stage}/results/.gitignore" ]] || fail "a source or a .gitignore is gone"
  [[ -e "${stage}/not-run/b.R" && -e "${stage}/not-run/fit.Rds" &&
    -e "${stage}/not-run/results/table.txt" &&
    -e "${stage}/models/not-run/fit.Rds" ]] || fail "a file in not-run/ is gone"
  # the list, and the two files that no script wrote again
  list="$(ls "${work}/tmp/"*-manFoo-clean-data-*.txt)"
  [[ "$(wc -l < "${list}")" == "3" ]] || fail "the list: $(cat "${list}")"
  has "${out}" "CLEAN_DATA=1: 2 of 3 removed files were not written again:"
  has "${out}" "  .setup/data-analysis/old.Rds"
  has "${out}" "  .setup/data-analysis/results/sub/fit.Rds"
  hasnt "${out}" "  .setup/data-analysis/results/table.txt"
  # CLEAN_DATA_FILES: the project's own outputs go too; nothing outside it
  mkdir -p "${foo}/.setup/data-private" "${foo}/.setup/latex/figures/pdf"
  touch "${foo}/.setup/data-private/d.Rds" "${foo}/.setup/data-private/raw.csv" \
    "${foo}/.setup/latex/figures/pdf/a.pdf" "${foo}/.setup/latex/figures/pdf/b.pdf" \
    "${foo}/.setup/latex/figures/pdf/keep.txt" "${base}/outside.txt"
  out="$(PUSH=0 CLEAN_DATA=1 CLEAN_DATA_FILES=".setup/data-private/d.Rds \
.setup/latex/figures/pdf/*.pdf .setup/none/*.x ${base}/outside.txt ../x" bash "${make}")"
  has "${out}" "CLEAN_DATA=1: removed 4 files"
  has "${out}" "CLEAN_DATA_FILES: not inside the project, left alone: ${base}/outside.txt"
  has "${out}" "CLEAN_DATA_FILES: not inside the project, left alone: ../x"
  has "${out}" "  .setup/latex/figures/pdf/a.pdf"
  [[ ! -e "${foo}/.setup/data-private/d.Rds" && ! -e "${foo}/.setup/latex/figures/pdf/b.pdf" ]] ||
    fail "a file of CLEAN_DATA_FILES is still there"
  [[ -e "${foo}/.setup/data-private/raw.csv" && -e "${foo}/.setup/latex/figures/pdf/keep.txt" &&
    -e "${base}/outside.txt" ]] || fail "CLEAN_DATA_FILES removed a file it does not name"
  # a publish: the newest rProject first, then make release; a failure keeps its code
  out="$(bash "${make}")"
  has "${out}" "published: make release (PUSH=1)"
  has "${out}" "moved to the newest first (PUSH=1)"
  has "${out}" "ran: make upgrade"
  has "${out}" "ran: make release"
  hasnt "${out}" "ran: make project"
  [[ "$(tail -n 2 <<< "${out}")" == $'rProject 0.0.1 -> 0.0.2 (abcdef1)\ndone' ]] ||
    fail "the last lines of a publish: ${out}"
  out="$(FAIL_RELEASE=1 bash "${make}")" && fail "a failed release passed"
  has "${out}" "rProject 0.0.1 -> 0.0.2 (abcdef1)"
  hasnt "${out}" "done"
}
# the image block of .sim/make.sh and rp sif-pin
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
# rp start warns above 70% of the file limit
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
  # the private repository does not track claude.txt: wrap does not wait for it
  has "${out}" "claude.txt stays local: the private repository does not track it"
  hasnt "${out}" "a later send"
  [[ ! -e .verify/.setup/notes/claude.txt ]] || fail "claude.txt was sent"
}
# the mirror (.setup/repo/private-mirror.md): send.sh pushes the sent commit
# there after the verify; rp mirror says where it is and pushes what is missing
test_mirror() {
  local out mirror="${base}/mirror/manFoo.git"
  bash .setup/scripts/verify.sh > /dev/null
  has "$(rp mirror)" "mirror: manFoo: no mirror (.setup/repo/private-mirror.md)"
  echo "none" > .setup/repo/private-mirror.md
  has "$(rp mirror)" "mirror: manFoo: no mirror"
  # the first push creates it (a bare stand-in here)
  git init -q --bare "${mirror}"
  echo "${mirror}" > .setup/repo/private-mirror.md
  has "$(rp mirror --check)" "mirror: manFoo: behind ( there, "
  [[ -z "$(git --git-dir="${mirror}" for-each-ref)" ]] || fail "--check pushed"
  has "$(rp mirror)" "mirror: manFoo: pushed "
  has "$(rp mirror)" "mirror: manFoo: up to date at "
  # a send reaches the mirror too
  change
  out="$(bash .setup/scripts/send.sh "${work}/sif/docs.sif" topic 2>&1)"
  has "${out}" "send.sh: mirror at "
  [[ "$(commits)" == "2" ]] || fail "not pushed"
  [[ "$(git --git-dir="${mirror}" rev-parse main)" == \
  "$(git --git-dir="${remote}/manFoo.git" rev-parse main)" ]] ||
    fail "the mirror is not at the sent commit"
  # a mirror that cannot be reached does not fail the send; rp mirror stops
  echo "${base}/mirror/none.git" > .setup/repo/private-mirror.md
  echo "x <- 3" > R/a.R
  echo "| 2026-01-03 | (pending) | 2026-01-02-topic.md | again | |" \
    >> .setup/logs/index.md
  out="$(bash .setup/scripts/send.sh "${work}/sif/docs.sif" topic 2>&1)"
  has "${out}" "send.sh: mirror NOT pushed"
  [[ "$(commits)" == "3" ]] || fail "the send failed with the mirror"
  out="$(rp mirror 2>&1)" && fail "rp mirror passed without a mirror"
  has "${out}" "STOPPED: the push to"
  out="$(rp mirror a b 2>&1)" && fail "rp mirror took two arguments"
  has "${out}" "usage: rp mirror"
}
# rp mirror all: every project with a clone and an address, one line for each
# that is behind or failed; --check pushes nothing; rp start names a mirror
# that is behind, and is silent when it is up to date, absent, or unreachable
test_mirror_all() {
  local out p before
  bash .setup/scripts/verify.sh > /dev/null
  hasnt "$(rp start)" "rp mirror"
  # manUp: up to date; manBehind, manFoo: behind; manGone: no such mirror;
  # manNone: none; manNew: no address; manBare: no clone
  for p in manUp manBehind manGone manNone manNew; do
    mkdir -p "${work}/${p}/.setup/repo"
    git clone -q "${remote}/manFoo.git" "${work}/${p}/.verify"
  done
  mkdir -p "${work}/manBare/.setup/repo" "${base}/mirror"
  for p in manFoo manUp manBehind manBare; do
    git init -q --bare "${base}/mirror/${p}.git"
    echo "${base}/mirror/${p}.git" > "${work}/${p}/.setup/repo/private-mirror.md"
  done
  echo "${base}/mirror/none.git" > "${work}/manGone/.setup/repo/private-mirror.md"
  echo "none" > "${work}/manNone/.setup/repo/private-mirror.md"
  git -C "${work}/manUp/.verify" push -q "${base}/mirror/manUp.git" HEAD:refs/heads/main
  out="$(rp mirror all --check 2>&1)" && fail "a failed project passed"
  has "${out}" "mirror: manFoo: behind ("
  has "${out}" "mirror: manBehind: behind ("
  has "${out}" "mirror: manGone: STOPPED: no answer from "
  has "${out}" "mirror all: 4 projects: 1 up to date, 2 behind, 1 failed; 2 without an address"
  hasnt "${out}" "manUp"
  hasnt "${out}" "manBare"
  [[ "$(wc -l <<< "${out}")" == "4" ]] || fail "not 4 lines: ${out}"
  [[ -z "$(git --git-dir="${base}/mirror/manFoo.git" for-each-ref)" ]] ||
    fail "--check pushed"
  # rp start: behind, then unreachable
  has "$(rp start)" "mirror: manFoo: behind ("
  echo "${base}/mirror/none.git" > .setup/repo/private-mirror.md
  hasnt "$(rp start)" "mirror: manFoo"
  echo "${base}/mirror/manFoo.git" > .setup/repo/private-mirror.md
  # the push: a failed project does not stop the others
  out="$(rp mirror all 2>&1)" && fail "a failed push passed"
  has "${out}" "mirror: manFoo: pushed "
  has "${out}" "mirror: manBehind: pushed "
  has "${out}" "mirror: manGone: STOPPED: the push to "
  has "${out}" "mirror all: 4 projects: 1 up to date, 2 pushed, 1 failed; 2 without an address"
  before="$(git --git-dir="${remote}/manFoo.git" rev-parse main)"
  [[ "$(git --git-dir="${base}/mirror/manFoo.git" rev-parse main)" == "${before}" ]] ||
    fail "the mirror is not at the head"
  echo "none" > "${work}/manGone/.setup/repo/private-mirror.md"
  out="$(rp mirror all --check)"
  [[ "${out}" == "mirror all: 3 projects: 3 up to date, 0 behind, 0 failed; 3 without an address" ]] ||
    fail "not only the summary: ${out}"
  hasnt "$(rp start)" "mirror: manFoo"
}
# the calls of rp mirror all are bounded: at most 4 projects at a time, and a
# remote that hangs is given up after RP_MIRROR_TIMEOUT
test_mirror_bounds() {
  local out p real most start
  bash .setup/scripts/verify.sh > /dev/null
  real="$(command -v git)"
  mkdir -p "${base}/running"
  # ls-remote of a mirror takes a while and notes how many run; "hang" hangs
  cat > "${base}/bin/git" <<STUB
#!/usr/bin/env bash
if [[ "\$*" == *"ls-remote"*"hang.git"* ]]; then exec sleep 60; fi
if [[ "\$*" == *"ls-remote"*"/mirror/"* ]]; then
  : > "${base}/running/\$\$"
  ls "${base}/running" | wc -l >> "${base}/most"
  sleep 0.5
  rm -f "${base}/running/\$\$"
fi
exec "${real}" "\$@"
STUB
  chmod +x "${base}/bin/git"
  for p in {1..9}; do
    mkdir -p "${work}/man${p}/.setup/repo"
    "${real}" clone -q "${remote}/manFoo.git" "${work}/man${p}/.verify"
    "${real}" init -q --bare "${base}/mirror/man${p}.git"
    echo "${base}/mirror/man${p}.git" > "${work}/man${p}/.setup/repo/private-mirror.md"
  done
  has "$(rp mirror all --check)" "mirror all: 9 projects: 0 up to date, 9 behind, 0 failed"
  most="$(sort -n "${base}/most" | tail -n 1)"
  [[ ${most} -ge 2 && ${most} -le 4 ]] || fail "${most} at a time"
  echo "${base}/mirror/hang.git" > .setup/repo/private-mirror.md
  start="${SECONDS}"
  out="$(RP_MIRROR_TIMEOUT=1 rp mirror --check 2>&1)" && fail "a hanging mirror passed"
  has "${out}" "STOPPED: no answer from "
  [[ $((SECONDS - start)) -lt 20 ]] || fail "it waited"
  out="$(RP_MIRROR_TIMEOUT=x rp mirror 2>&1)" && fail "a bad timeout passed"
  has "${out}" "is not a number"
}
# share.sh: the shared commit goes to the share repository's mirror too, and a
# failed mirror push does not fail the share
test_share_mirror() {
  local out script=.setup/scripts/share.sh share="${remote}/manFoo-share.git"
  local mirror="${base}/mirror/manFoo-share.git" image="${work}/sif/docs.sif"
  cp "${src}/inst/template/common/dot-setup/scripts/share.sh" "${script}"
  echo "jeksterslab-psu/manFoo-share" > .setup/repo/share-github.md
  git init -q --bare "${share}"
  git --git-dir="${share}" symbolic-ref HEAD refs/heads/main
  git -C "${base}/first" push -q "${share}" HEAD:refs/heads/main
  # make share commits to the clone, unless SAME is set
  cat > "${base}/bin/apptainer" <<'STUB'
#!/usr/bin/env bash
[[ -z "${SAME:-}" ]] || exit 0
git -C ../share/manFoo commit -q --allow-empty -m "a clean copy"
STUB
  # no address, and none: as before
  out="$(bash "${script}" "${image}" stem 2>&1)"
  has "${out}" "share.sh: pushed "
  hasnt "${out}" "mirror"
  echo "none" > .setup/repo/share-mirror.md
  hasnt "$(bash "${script}" "${image}" stem 2>&1)" "mirror"
  # a mirror that cannot be reached: one line, and the share is done
  echo "${mirror}" > .setup/repo/share-mirror.md
  out="$(bash "${script}" "${image}" stem 2>&1)" || fail "the share failed"
  has "${out}" "share.sh: pushed "
  has "${out}" "share.sh: mirror NOT pushed (${mirror}): share again, later"
  has "${out}" "Now click"
  [[ "$(git --git-dir="${share}" rev-list --count main)" == "4" ]] || fail "not shared"
  # nothing new to share: the mirror still catches up
  git init -q --bare "${mirror}"
  out="$(SAME=1 bash "${script}" "${image}" stem 2>&1)"
  has "${out}" "share.sh: nothing to push."
  has "${out}" "share.sh: mirror at "
  [[ "$(git --git-dir="${mirror}" rev-parse main)" == \
  "$(git --git-dir="${share}" rev-parse main)" ]] ||
    fail "the mirror is not at the shared commit"
}

# the private repository tracks claude.txt: it is sent when the log lists it,
# and otherwise goes with a later send
test_wrap_tracked() {
  local out
  bash .setup/scripts/verify.sh > /dev/null
  mkdir -p .verify/.setup/notes
  echo "cd old" > .verify/.setup/notes/claude.txt
  git -C .verify add --all
  git -C .verify commit -q -m "the resume commands"
  git -C .verify push -q origin HEAD:refs/heads/main
  change
  out="$(rp wrap topic 2>&1)"
  has "${out}" "claude.txt is not in the log: it goes with a later send"
  hasnt "${out}" "stays local"
  has "${out}" "sent: "
  echo "x <- 3" > R/a.R
  echo "- third task" >> .setup/ai/handoff.md
  echo "- .setup/notes/claude.txt" >> .setup/logs/2026-01-02-topic.md
  echo "| 2026-01-02 | (pending) | 2026-01-02-topic.md | a fix-up | |" \
    >> .setup/logs/index.md
  out="$(rp wrap topic --fixup 2>&1)"
  hasnt "${out}" "claude.txt is not in the log"
  hasnt "${out}" "stays local"
  has "$(cat .verify/.setup/notes/claude.txt)" "claude --resume new"
}
# a pull rewrites no file of the clone that did not change (on NFS, a rewritten
# script that runs leaves a .nfs* file, and Send() stops), and rp removes its copy
test_wrap_clone() {
  local out
  bash .setup/scripts/verify.sh > /dev/null
  # a second name of the file: a rewritten file is a new one, under any inode
  ln .verify/R/a.R "${base}/a.R"
  # ln changes the file's ctime, and git compares it in whole seconds: without
  # this, a second that passes between the clone and ln makes the pull rewrite it
  git -C .verify update-index -q --refresh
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
  # send.sh itself refuses too, whoever calls it
  local out
  out="$(bash .setup/scripts/send.sh "${work}/sif/docs.sif" topic 2>&1)" &&
    fail "send.sh sent a log with a TODO"
  has "${out}" "has a TODO: fill it in; nothing was sent"
  [[ "$(commits)" == "1" ]] || fail "send.sh pushed"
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
  hasnt "${out}" "tmp:"
  # the project's folders in tmp: one the handoff names, one it does not
  mkdir -p "${work}/tmp/2026-01-02-kept" "${work}/tmp/2026-01-02-loose" \
    "${work}/tmp/2026-01-02-other" "${work}/tmp/2026-01-02-unowned"
  printf 'project: manFoo\nwhy: a test\n' > "${work}/tmp/2026-01-02-kept/OWNER"
  printf 'project: manFoo\nwhy: a test\n' > "${work}/tmp/2026-01-02-loose/OWNER"
  printf 'project: manBar\n' > "${work}/tmp/2026-01-02-other/OWNER"
  touch "${work}/tmp/2026-01-02-loose/a.txt"
  echo "- scratch: tmp/2026-01-02-kept" >> .setup/ai/handoff.md
  out="$(rp wrap)"
  has "${out}" "tmp: 2026-01-02-loose (2 files) is not in the handoff"
  has "${out}" "tmp: 1 folders kept by the handoff, 1 to remove; 3 files"
  hasnt "${out}" "2026-01-02-other"
  [[ -d "${work}/tmp/2026-01-02-loose" ]] || fail "wrap removed a folder"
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

# share.sh and pub.sh: a review never leaves the machine, and a project whose
# public repository is none is not published
test_local_only() {
  local out d="${base}/clone"
  : > "${base}/image.sif"
  echo "jeksterslab-psu/manFoo-share" > .setup/repo/share-github.md
  sed -i 's/"man"/"review"/' .setup/scripts/project.R
  out="$(bash "${work}/rProject/inst/template/common/dot-setup/scripts/share.sh" \
    "${base}/image.sif" manFoo-001 2>&1)" && fail "share.sh shared a review"
  has "${out}" "share.sh: a review is local only"
  [[ ! -e "${work}/share" ]] || fail "share.sh made a clone"
  # shellcheck disable=SC1090
  source <(sed -n '/^local_only() {$/,/^}$/p' "${work}/rProject/.setup/scripts/pub.sh")
  declare -F local_only > /dev/null || fail "no local_only in pub.sh"
  has "$(grep -A 1 'local_only "' "${work}/rProject/.setup/scripts/pub.sh")" "&& fail"
  mkdir -p "${d}/.setup/scripts" "${d}/.setup/repo"
  echo 'type <- "man"' > "${d}/.setup/scripts/project.R"
  ! local_only "${d}" || fail "a project with no public-github.md is local only"
  echo "ijapesigan/manFoo" > "${d}/.setup/repo/public-github.md"
  ! local_only "${d}" || fail "a public project is local only"
  echo "none" > "${d}/.setup/repo/public-github.md"
  local_only "${d}" || fail "public none is published"
  echo "ijapesigan/manFoo" > "${d}/.setup/repo/public-github.md"
  echo 'type <- "review"' > "${d}/.setup/scripts/project.R"
  local_only "${d}" || fail "a review is published"
}

# rp data with a stand-in for gh (a repository is a folder, a release a folder in it):
# nothing reaches GitHub
test_data() {
  local out results=".setup/data-analysis/results" store="${base}/gh"
  local held="${base}/gh/jeksterslab-psu/manFoo-data"
  mkdir -p "${store}" "${results}" .setup/data-private
  cat > "${base}/bin/gh" <<'STUB'
#!/usr/bin/env bash
set -Eeuo pipefail
store="${GH_STORE:?}"
arg() {
  local want="$1"
  shift
  while [[ $# -gt 1 ]]; do
    if [[ "$1" == "${want}" ]]; then
      echo "$2"
      return
    fi
    shift
  done
}
repo="$(arg --repo "$@")"
case "$1 $2" in
  "repo view") [[ -d "${store}/$3" ]] ;;
  "repo create") mkdir -p "${store}/$3" ;;
  "release view")
    [[ -d "${store}/${repo}/$3" ]] || exit 1
    if [[ "$*" == *"--json assets"* ]]; then
      for f in "${store}/${repo}/$3"/*; do
        [[ -f "${f}" ]] || continue
        if [[ "$*" == *".size"* ]]; then
          printf '%s\t%s\n' "${f##*/}" "$(stat -c %s "${f}")"
        else
          echo "${f##*/}"
        fi
      done
    fi
    ;;
  "release create")
    [[ -z "${GH_FAIL:-}" ]] || exit 1
    tag="$3"
    mkdir -p "${store}/${repo}/${tag}"
    shift 3
    while [[ $# -gt 0 ]]; do
      case "$1" in
        --repo | --title | --notes) shift 2 ;;
        *)
          cp -L "$1" "${store}/${repo}/${tag}/"
          echo "${1##*/}" >> "${store}/uploads"
          shift
          ;;
      esac
    done
    ;;
  "release download")
    f="${store}/${repo}/$3/$(arg --pattern "$@")"
    [[ -f "${f}" ]] || exit 1
    cp "${f}" "$(arg --dir "$@")/"
    ;;
  *) exit 1 ;;
esac
STUB
  chmod +x "${base}/bin/gh"
  export GH_STORE="${store}" RP_TODAY=2026-01-02
  echo "jeksterslab-psu/manFoo" > .setup/repo/private-github.md
  echo one > "${results}/fit.Rds"
  echo two > "${results}/a b.txt"
  echo secret > .setup/data-private/x.csv
  # no data repository yet: nothing to do; a dry run creates nothing
  has "$(rp data status manFoo)" "has no data repository"
  out="$(rp data put manFoo --dry-run "${results}/fit.Rds")"
  has "${out}" "data put (dry run): 1 files, 4 bytes, to jeksterslab-psu/manFoo-data"
  [[ ! -e "${held}" && ! -e .setup/repo/data.tsv ]] || fail "a dry run wrote"
  # put: the repository, one release, the rows
  out="$(rp data put manFoo "${results}/fit.Rds" "${results}/a b.txt")"
  has "${out}" "creating the private repository jeksterslab-psu/manFoo-data"
  has "${out}" "data put: 2 files, 8 bytes; release 2026-01-02-1"
  [[ -f "${held}/2026-01-02-1/dot-setup__data-analysis__results__fit.Rds" &&
    -f "${held}/2026-01-02-1/dot-setup__data-analysis__results__a_b.txt" ]] ||
    fail "the assets: $(ls "${held}/2026-01-02-1")"
  [[ "$(cat .setup/repo/private-data.md)" == "jeksterslab-psu/manFoo-data" ]] ||
    fail "private-data.md"
  [[ "$(head -n 1 .setup/repo/data.tsv)" == $'path\trelease\tasset\tbytes\tsha256\tdate' ]] ||
    fail "the header"
  has "$(cat .setup/repo/data.tsv)" \
    "${results}/fit.Rds"$'\t'"2026-01-02-1"$'\t'"dot-setup__data-analysis__results__fit.Rds"$'\t'"4"
  # an unchanged file is not uploaded again; a changed one gets a new release and row
  has "$(rp data put manFoo "${results}/fit.Rds")" "0 files (1 unchanged"
  echo three > "${results}/fit.Rds"
  has "$(rp data put manFoo "./${results}/fit.Rds")" "release 2026-01-02-2"
  [[ "$(grep -c fit.Rds .setup/repo/data.tsv)" == "1" &&
    "$(wc -l < "${store}/uploads")" == "3" ]] || fail "the row was not replaced"
  # refused: restricted data, a path outside the project, a missing file, a tracked file
  out="$(rp data put manFoo .setup/data-private/x.csv 2>&1)" && fail "restricted data passed"
  has "${out}" "restricted data"
  out="$(rp data put manFoo ../rProject/.setup/scripts/rp 2>&1)" && fail "outside passed"
  has "${out}" "outside the project"
  out="$(rp data put manFoo none.Rds 2>&1)" && fail "a missing file passed"
  git clone -q "${remote}/manFoo.git" .verify
  out="$(rp data put manFoo R/a.R 2>&1)" && fail "a tracked file passed"
  has "${out}" "is in the private repository"
  # a failed upload records nothing
  echo four > "${results}/new.Rds"
  out="$(GH_FAIL=1 rp data put manFoo "${results}/new.Rds" 2>&1)" && fail "a failed upload passed"
  has "${out}" "nothing was recorded"
  hasnt "$(cat .setup/repo/data.tsv)" "new.Rds"
  # status and get: a missing file is fetched and checked; a file that differs stays
  rm "${results}/fit.Rds"
  echo changed > "${results}/a b.txt"
  out="$(rp data status manFoo)"
  has "${out}" "missing here: ${results}/fit.Rds"
  has "${out}" "0 present, 1 missing, 1 differ"
  has "$(rp data get manFoo --dry-run)" "(dry run): ${results}/fit.Rds from 2026-01-02-2"
  [[ ! -e "${results}/fit.Rds" ]] || fail "a dry run fetched"
  out="$(rp data get manFoo)"
  has "${out}" "a b.txt differs from its row (kept as it is)"
  has "${out}" "data get: 1 fetched, 0 present, 1 differ, 0 failed"
  [[ "$(cat "${results}/fit.Rds")" == "three" && "$(cat "${results}/a b.txt")" == "changed" ]] ||
    fail "get: the files"
  # a download with another checksum is not kept
  rm "${results}/fit.Rds"
  echo bad > "${held}/2026-01-02-2/dot-setup__data-analysis__results__fit.Rds"
  out="$(rp data get manFoo "${results}/fit.Rds")" && fail "a wrong checksum passed"
  has "${out}" "does not match its SHA-256 (not kept)"
  [[ ! -e "${results}/fit.Rds" ]] || fail "a wrong download was kept"
  has "$(REMOTE=1 rp data status manFoo)" "0 without an asset"
}

# rp data: a failed first upload is not "nothing to do"
test_data_first_failure() {
  local out
  cat > "${base}/bin/gh" <<'STUB'
#!/usr/bin/env bash
case "$1 $2" in
  "repo create") exit 0 ;;
  *) exit 1 ;;
esac
STUB
  chmod +x "${base}/bin/gh"
  echo "jeksterslab-psu/manFoo" > .setup/repo/private-github.md
  echo one > fit.Rds
  out="$(rp data put manFoo fit.Rds 2>&1)" && fail "a failed upload passed"
  has "${out}" "nothing was recorded"
  out="$(rp data get manFoo 2>&1)" && fail "get passed without a manifest"
  has "${out}" "no upload was"
}

# rp data pack and unpack
test_data_pack() {
  local out o=".sim/output"
  mkdir -p "${o}/layer2/a"
  echo one > "${o}/layer2/cell 1.Rds"
  echo two > "${o}/layer2/a/cell-2.Rds"
  has "$(rp data pack manFoo --dry-run layer2 1.0.0)" "2 files as ${o}/layer2-1.0.0.tar.gz"
  [[ ! -e "${o}/layer2-1.0.0.tar.gz" ]] || fail "a dry run packed"
  has "$(rp data pack manFoo layer2 1.0.0)" "data pack: 2 files"
  [[ "$(wc -l < "${o}/layer2-1.0.0.sha256")" == "2" && -f "${o}/layer2/cell 1.Rds" ]] ||
    fail "pack: the list or the source"
  out="$(rp data pack manFoo layer2 1.0.0 2>&1)" && fail "packed twice"
  has "${out}" "packed already"
  # unpack: not over files; the same files come back
  out="$(rp data unpack manFoo layer2 1.0.0 2>&1)" && fail "unpacked over files"
  has "${out}" "holds files"
  mv "${o}/layer2" "${base}/layer2"
  has "$(rp data unpack manFoo layer2 1.0.0)" "data unpack: 2 files"
  diff -r "${base}/layer2" "${o}/layer2" || fail "unpack: the files"
  # a wrong checksum keeps nothing
  rm -r "${o}/layer2"
  sed -i '1s/^./x/' "${o}/layer2-1.0.0.sha256"
  out="$(rp data unpack manFoo layer2 1.0.0 2>&1)" && fail "a wrong checksum passed"
  has "${out}" "nothing was kept"
  [[ ! -e "${o}/layer2" && -z "$(find "${o}" -name '.unpack.*')" ]] || fail "unpack: leftovers"
  # refused: a link, a name like a secret, a path as a name, no folder
  mkdir "${o}/b" "${o}/c"
  ln -s ../layer2 "${o}/b/link"
  out="$(rp data pack manFoo b 1 2>&1)" && fail "a link passed"
  has "${out}" "links or files"
  echo x > "${o}/c/my-secrets.R"
  out="$(rp data pack manFoo c 1 2>&1)" && fail "a secret name passed"
  out="$(rp data pack manFoo ../../R 1 2>&1)" && fail "a path passed"
  has "${out}" "plain names"
  out="$(rp data pack manFoo none 1 2>&1)" && fail "a missing study passed"
  has "${out}" "no folder"
}

# verify.sh: a library that is not next to the project is cloned into .clones/,
# refreshed later, and left out when it cannot be read
test_verify_clones() {
  local lib="${base}/libA" clone="${work}/.clones/cran-libA"
  git init -q --bare "${remote}/cran-libA.git"
  git init -q "${lib}"
  mkdir "${lib}/R"
  echo "x <- 1" > "${lib}/R/libA-foo.R"
  git -C "${lib}" add --all
  git -C "${lib}" commit -q -m one
  git -C "${lib}" push -q "${remote}/cran-libA.git" HEAD:refs/heads/main
  git -C "${remote}/cran-libA.git" symbolic-ref HEAD refs/heads/main
  mkdir -p .setup/r-dependencies/{libA,libNone,libB} "${work}/devel-libB/.verify/R"
  bash .setup/scripts/verify.sh > /dev/null
  [[ "$(cat "${clone}/R/libA-foo.R")" == "x <- 1" ]] || fail "no clone"
  [[ "$(ls -A "${work}/.clones")" == "cran-libA" ]] || fail "other clones: $(ls -A "${work}/.clones")"
  echo "x <- 2" > "${lib}/R/libA-foo.R"
  git -C "${lib}" commit -q -a -m two
  git -C "${lib}" push -q "${remote}/cran-libA.git" HEAD:refs/heads/main
  bash .setup/scripts/verify.sh > /dev/null
  [[ "$(cat "${clone}/R/libA-foo.R")" == "x <- 2" ]] || fail "the clone was not refreshed"
}

# make status WRITE=1: a project without a folder keeps its row while its
# private repository exists
test_status_keeps() {
  local list="${work}/rProject/.setup/ai/repos.md" out
  cat > "${base}/bin/gh" <<'STUB'
#!/usr/bin/env bash
[[ "$*" == "api repos/jeksterslab-psu/"* && "$*" != *gone* && "$*" != *contents* ]]
STUB
  chmod +x "${base}/bin/gh"
  echo "jeksterslab-psu/manFoo" > .setup/repo/private-github.md
  printf '| Project | Type | Private |\n|---|---|---|\n' > "${list}"
  printf '| %s | lib | jeksterslab-psu/%s | none |\n' lib-a lib-a lib-gone lib-gone manFoo old \
    >> "${list}"
  RP_ROOT="${work}/rProject" bash "${work}/rProject/inst/template/package/dot-setup/scripts/repo-status.sh" \
    SET=man WRITE=1 > /dev/null
  out="$(cat "${list}")"
  has "${out}" "| lib-a | lib | jeksterslab-psu/lib-a |"
  hasnt "${out}" "lib-gone"
  [[ "$(grep -c '^| manFoo ' "${list}")" == "1" ]] || fail "manFoo: ${out}"
  hasnt "${out}" "psu/old"
}

# rp lib-inbox: with a lib-* folder missing, all lib-* come from .clones/
test_lib_inbox_clones() {
  local lib="${base}/lib" out name=lib-1910-1919-article
  git init -q --bare "${remote}/${name}.git"
  git init -q "${lib}"
  echo a > "${lib}/a"
  git -C "${lib}" add --all
  git -C "${lib}" commit -q -m one
  git -C "${lib}" push -q "${remote}/${name}.git" HEAD:refs/heads/main
  git -C "${remote}/${name}.git" symbolic-ref HEAD refs/heads/main
  printf '| Project | Type |\n|---|---|\n| %s | lib |\n' "${name}" \
    > "${work}/rProject/.setup/ai/repos.md"
  mkdir -p "${work}/organize-lib/inbox"
  # the root, the third argument of the R script
  # shellcheck disable=SC2016
  printf '#!/usr/bin/env bash\necho "${@: -2:1}"\n' > "${base}/bin/apptainer"
  out="$(rp lib-inbox)"
  has "${out}" "1 lib-* clones"
  has "${out}" "${work}/.clones"
  [[ -f "${work}/.clones/${name}/a" ]] || fail "no clone"
  has "$(rp lib-inbox)" "${work}/.clones"
  # the folder is there: no clone is used
  mkdir "${work}/${name}"
  hasnt "$(rp lib-inbox)" ".clones"
  # one that cannot be cloned stops the scan
  printf '| lib-2000-2009-none | lib |\n' >> "${work}/rProject/.setup/ai/repos.md"
  out="$(rp lib-inbox 2>&1)" && fail "an incomplete library passed"
  has "${out}" "cannot clone lib-2000-2009-none"
}

# rp audit: the folder of the files that are only here (never one that holds
# files of the repository), and a PDF that differs
test_audit_groups() {
  local out list=".setup/repo/local-only.tsv"
  local detail="${work}/tmp/2026-01-02-audit.manFoo.detail.tsv"
  export RP_TODAY=2026-01-02
  (
    cd "${base}/first"
    mkdir -p .setup/latex
    echo "pdf 1" > .setup/latex/fig.pdf
    echo "tex" > .setup/latex/a.Rtex
    git add --all
    git commit -q -m "a figure"
    git push -q "${remote}/manFoo.git" HEAD:refs/heads/main
  )
  git clone -q "${remote}/manFoo.git" .verify
  mkdir -p .setup/latex/clean/doc/figures .setup/ai/notes/sub tests/testthat
  echo "pdf 2" > .setup/latex/fig.pdf
  echo "tex" > .setup/latex/a.Rtex
  echo a > .setup/latex/clean/doc/doc.tex
  echo b > .setup/latex/clean/doc/figures/f.txt
  echo n > .setup/ai/notes/n.txt
  echo m > .setup/ai/notes/sub/m.txt
  echo "y <- 1" > R/new.R
  echo "t" > tests/testthat/test-a.R
  out="$(rp audit --write)"
  has "${out}" "1 differ, "
  has "${out}" "1 of the files that differ are PDFs"
  has "${out}" "6 only here"
  has "${out}" "4 rows added to .setup/repo/local-only.tsv"
  has "$(cat "${detail}")" "differs"$'\t'".setup/latex/fig.pdf"$'\t'"PDF: compare with Verify()"
  has "$(cat "${detail}")" "only here"$'\t'".setup/latex/clean/doc"$'\t'"2 files"
  has "$(cat "${detail}")" "only here"$'\t'".setup/ai/notes"$'\t'"2 files"
  # generated, and what a journal received is archived: filled in, no TODO
  clean_row=".setup/latex/clean/doc"$'\t'"generated"$'\t'"make latexclean; "
  clean_row+="submitted copies in .setup/submitted/"
  has "$(cat "${list}")" "${clean_row}"
  has "$(cat "${list}")" "R/new.R"$'\t'"unknown"$'\t'"TODO"
  # tests/ holds no file of the repository: the folder the files share
  has "$(cat "${list}")" "tests/testthat"$'\t'"unknown"$'\t'"TODO"
  hasnt "$(cat "${list}")" ".setup/latex"$'\t'
}

# rp audit: the classes of a project's files, the list, and the table of all
test_audit() {
  local out list=".setup/repo/local-only.tsv"
  local detail="${work}/tmp/2026-01-02-audit.manFoo.detail.tsv"
  export RP_TODAY=2026-01-02
  # no clone: nothing to compare with
  has "$(rp audit)" "audit: manFoo: check; .verify no .verify"
  git clone -q "${remote}/manFoo.git" .verify
  has "$(rp audit)" "audit: manFoo: pass; .verify as pulled"
  has "$(REMOTE=1 rp audit manFoo)" "audit: manFoo: pass; .verify current"
  # a changed file, files that make rebuilds, a secret by its name, and
  # files that are only here
  echo "x <- 2" > R/a.R
  mkdir -p .sim/output .library/pkg detritus man .sif
  echo one > .sim/output/a.Rds
  echo two > .sim/output/b.Rds
  echo lib > .library/pkg/DESCRIPTION
  echo tex > detritus/a.tex
  echo rd > man/a.Rd
  echo image > .sif/docs.sif
  echo token > .Renviron
  echo note > loose.txt
  out="$(rp audit manFoo)"
  has "${out}" "audit: manFoo: check; .verify as pulled"
  has "${out}" "1 differ, "
  has "${out}" "0 listed, 3 only here"
  has "${out}" "1 secret names; details: ${detail}"
  [[ "$(wc -l <<< "${out}")" == "1" ]] || fail "more than one line: ${out}"
  has "$(cat "${detail}")" "manFoo"$'\t'"differs"$'\t'"R/a.R"
  has "$(cat "${detail}")" "only here"$'\t'".sim/output"$'\t'"2 files"
  has "$(cat "${detail}")" "only here"$'\t'"loose.txt"
  has "$(cat "${detail}")" "secret name"$'\t'".Renviron"$'\t'"not opened"
  hasnt "$(cat "${detail}")" ".library"
  hasnt "$(cat "${detail}")" "docs.sif"
  [[ ! -e "${list}" ]] || fail "the audit wrote the list without --write"
  # --write: a row each, with TODO; such a row does not count, and is not
  # added twice
  has "$(rp audit --write)" "2 rows added to .setup/repo/local-only.tsv"
  [[ "$(head -n 1 "${list}")" == $'path\tkind\twhere' ]] || fail "the header"
  has "$(cat "${list}")" ".sim/output"$'\t'"simulation output"$'\t'"TODO"
  has "$(cat "${list}")" "loose.txt"$'\t'"unknown"$'\t'"TODO"
  out="$(rp audit --write)"
  has "${out}" "0 listed, 4 only here"
  has "${out}" "0 rows added"
  # the place is filled in, the rest is sent or deleted: the project passes
  printf 'path\tkind\twhere\n.sim/output\tsimulation output\t/storage/x\n' \
    > "${list}"
  rm loose.txt
  echo "x <- 1" > R/a.R
  has "$(rp audit)" "2 listed, 1 only here"
  cp "${list}" .verify/.setup/repo/
  git -C .verify add --all
  git -C .verify commit -q -m "the list"
  has "$(rp audit)" "audit: manFoo: check; .verify not as pulled"
  git -C .verify push -q origin HEAD:main
  out="$(rp audit)"
  has "${out}" "audit: manFoo: pass; .verify as pulled"
  has "${out}" " 0 differ, "
  has "${out}" "2 listed, 0 only here"
  # a row of the data manifest counts as listed
  mkdir -p .setup/data-analysis
  echo big > .setup/data-analysis/fit.Rds
  has "$(rp audit)" "1 only here"
  printf 'path\trelease\tasset\tbytes\tsha256\tdate\n%s\tr\ta\t4\ts\td\n' \
    ".setup/data-analysis/fit.Rds" > .verify/.setup/repo/data.tsv
  cp .verify/.setup/repo/data.tsv .setup/repo/data.tsv
  git -C .verify add --all
  git -C .verify commit -q -m "the manifest"
  git -C .verify push -q origin HEAD:main
  has "$(rp audit)" "audit: manFoo: pass"
  # all: one row per folder, not tmp; --write takes one project
  out="$(rp audit all)"
  has "${out}" "audit: 3 folders: 1 pass, 2 to check"
  has "${out}" "table: ${work}/tmp/2026-01-02-audit.tsv"
  has "$(cat "${work}/tmp/2026-01-02-audit.tsv")" "manFoo"$'\t'"pass"
  out="$(rp audit all --write 2>&1)" && fail "all --write passed"
  has "${out}" "--write takes one project"
  out="$(rp audit none 2>&1)" && fail "a missing folder passed"
  has "${out}" "no folder"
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
  # a Slurm job: the memory and time of make.sh hold, unless MEM or TIME is given
  printf '#!/usr/bin/env bash\necho "$*" > "%s/sbatch.args"\necho 1\n' "${base}" \
    > "${base}/bin/sbatch"
  printf '#!/usr/bin/env bash\n' > "${base}/bin/squeue"
  printf '#!/usr/bin/env bash\necho COMPLETED\n' > "${base}/bin/sacct"
  chmod +x "${base}/bin/"*
  res="$(PUSH=0 SLURM_POLL=0 bash "${run}" "${copy}" "${work}/sif/docs.sif" "${out}")"
  [[ "${res}" == "built" ]] || fail "a Slurm job: ${res}"
  hasnt "$(cat "${base}/sbatch.args")" "--mem"
  hasnt "$(cat "${base}/sbatch.args")" "--time"
  PUSH=0 SLURM_POLL=0 MEM=16G TIME=01:00:00 \
    bash "${run}" "${copy}" "${work}/sif/docs.sif" "${out}" > /dev/null
  has "$(cat "${base}/sbatch.args")" "--mem=16G --time=01:00:00"
  rm "${base}/bin/sbatch"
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

# free_files_check (rp-common.sh): silent without a quota line, one line and a
# stop under 100,000 free files
test_free_files() {
  local out
  # the inner shell expands $1
  # shellcheck disable=SC2016
  local check=(bash -c 'source "$1" && free_files_check' _
    "${work}/rProject/.setup/scripts/rp-common.sh")
  quota() {
    printf '#!/usr/bin/env bash\necho "%s   315.9 ( 1%%)   %s"\n' \
      "${base}/scratch" "$1" > "${base}/bin/check_storage_quotas"
    chmod +x "${base}/bin/check_storage_quotas"
  }
  mkdir -p "${base}/scratch"
  export RP_SCRATCH="${base}/scratch"
  out="$("${check[@]}")" || fail "stopped with no quota line: ${out}"
  [[ -z "${out}" ]] || fail "not silent with no quota line: ${out}"
  quota "784254 (78%)"
  out="$("${check[@]}")" || fail "stopped at 78%: ${out}"
  [[ -z "${out}" ]] || fail "not silent at 78%: ${out}"
  quota "905000 (91%)"
  out="$("${check[@]}")" && fail "did not stop at 91%"
  has "${out}" "${base}/scratch has 95000 files free of 1000000 (fewer than 100000)"
  [[ "$(wc -l <<< "${out}")" == "1" ]] || fail "more than one line: ${out}"
  out="$(RP_FREE_FILES=90000 "${check[@]}")" || fail "RP_FREE_FILES is not read: ${out}"
  out="$(RP_FILE_LIMIT=2000000 "${check[@]}")" || fail "RP_FILE_LIMIT is not read: ${out}"
}
# build-rproject.sh and pub.sh stop before they download when few files are
# free, in one line, and leave no folder and no copy of the script
test_free_files_stop() {
  local out
  mkdir -p "${base}/scratch" "${work}/rProject/.setup/repo"
  echo "ijapesigan/rProject" > "${work}/rProject/.setup/repo/public-github.md"
  printf '#!/usr/bin/env bash\necho "%s   315.9 ( 1%%)   950000 (95%%)"\n' \
    "${base}/scratch" > "${base}/bin/check_storage_quotas"
  chmod +x "${base}/bin/check_storage_quotas"
  export RP_SCRATCH="${base}/scratch"
  unset SLURM_JOB_ID
  out="$(bash "${work}/rProject/.setup/scripts/build-rproject.sh" "${work}/sif/docs.sif")" &&
    fail "build-rproject.sh did not stop"
  has "${out}" "build-rproject: STOPPED: ${base}/scratch has 50000 files free"
  hasnt "${out}" "folder kept"
  out="$(bash "${work}/rProject/.setup/scripts/pub.sh" cran)" && fail "pub.sh did not stop"
  has "${out}" "pub cran: STOPPED: ${base}/scratch has 50000 files free"
  hasnt "${out}" "folder kept"
  [[ -z "$(find "${work}/tmp" -mindepth 1 -maxdepth 1 -type d)" ]] ||
    fail "a stopped run left a folder: $(ls "${work}/tmp")"
  ! compgen -G "${work}/tmp/build-rproject-copy-*" > /dev/null ||
    fail "the copy of build-rproject.sh is still there"
}
# build-rproject.sh: a run that stops names the folder it keeps (with an OWNER
# file); a run that ends well (DRY_RUN=1, make.sh here) leaves its log, its
# status, and make.sh's output, and no folder
test_build_cleanup() {
  local out sha kept left mark=$'\xe2\x9c\x93'
  local run="${work}/rProject/.setup/scripts/build-rproject.sh"
  local private="${base}/private"
  unset SLURM_JOB_ID
  export BUILD=host DRY_RUN=1
  mkdir -p "${work}/rProject/.setup/repo" "${private}/.setup/logs" "${private}/.sim"
  echo "ijapesigan/rProject" > "${work}/rProject/.setup/repo/public-github.md"
  # GitHub answers both owners; the public version is 0.0.1
  printf '#!/usr/bin/env bash\necho "Hi jeksterslab-psu! Hi ijapesigan!"\n' > "${base}/bin/ssh"
  printf '#!/usr/bin/env bash\necho "Version: 0.0.1" | base64\n' > "${base}/bin/gh"
  chmod +x "${base}/bin/"*
  # the private rProject: version 0.0.2, a stand-in make.sh, no push in the index
  git init -q --bare "${remote}/rProject.git"
  git --git-dir="${remote}/rProject.git" symbolic-ref HEAD refs/heads/main
  git -C "${private}" init -q
  echo "Version: 0.0.2" > "${private}/DESCRIPTION"
  printf '#!/usr/bin/env bash\nexit 0\n' > "${private}/.sim/make.sh"
  printf '| Date | Commit | Log | Summary | Verified |\n|---|---|---|---|---|\n' \
    > "${private}/.setup/logs/index.md"
  git -C "${private}" add --all
  git -C "${private}" commit -q -m "first"
  git -C "${private}" push -q "${remote}/rProject.git" HEAD:refs/heads/main
  out="$(bash "${run}" "${work}/sif/docs.sif")" && fail "an unverified push passed"
  kept="$(compgen -G "${work}/tmp/*-build-rproject")" || fail "no folder: ${out}"
  has "${out}" "build-rproject: STOPPED: no private push"
  has "${out}" "folder kept: ${kept}; log: "
  [[ "$(wc -l <<< "${out}")" == "1" ]] || fail "more than one line: ${out}"
  [[ -d "${kept}/rProject/.git" ]] || fail "the download of a stopped run is gone"
  has "$(cat "${kept}/OWNER")" "project: rProject"
  has "$(cat "${kept}.status")" "folder kept: ${kept}"
  # the push is verified: the run ends well, and the folder goes
  sha="$(git -C "${private}" rev-parse --short=7 HEAD)"
  echo "| 2026-01-02 | ${sha} | 2026-01-02-topic.md | a change | ${mark} |" \
    >> "${private}/.setup/logs/index.md"
  git -C "${private}" commit -q -a -m "record"
  git -C "${private}" push -q "${remote}/rProject.git" HEAD:refs/heads/main
  out="$(bash "${run}" "${work}/sif/docs.sif")" ||
    fail "a good run stopped: ${out} $(tail -n 5 "${kept}.log")"
  has "${out}" "build-rproject: done; dry run, nothing pushed"
  [[ ! -e "${kept}" ]] || fail "a good run left its folder"
  left="$(cd "${work}/tmp" && printf '%s\n' * | sed 's/^[0-9-]*-build-rproject//' | tr '\n' ' ')"
  [[ "${left}" == ".log .make.out .status " ]] || fail "a good run left: ${left}"
}
# build-docs.sh, "in use": a job script uses an image only outside its comments,
# and a project's .sim/make.sh uses the image of its .sif/pull.sh or build.sh
test_docs_in_use() {
  local jobs="${base}/jobs" p
  # shellcheck disable=SC1090
  source <(sed -n '/^script_uses() {$/,/^}$/p' "${work}/rProject/.setup/scripts/build-docs.sh")
  declare -F script_uses > /dev/null || fail "no script_uses in build-docs.sh"
  mkdir -p "${jobs}/pinned/.sif" "${jobs}/built/.sif"
  for p in pinned built plain; do
    mkdir -p "${jobs}/${p}/.sim"
    cp "${work}/rProject/inst/template/once/sim-make.sh" "${jobs}/${p}/.sim/make.sh"
  done
  printf '# not docs.sif\nSIF_NAME=manfoo.sif\n' > "${jobs}/pinned/.sif/pull.sh"
  printf 'SIF_NAME=docs.sif\n' > "${jobs}/built/.sif/build.sh"
  printf '# uses ~/work/sif/docs.sif\necho hi\n' > "${jobs}/comment.sh"
  printf 'apptainer exec ~/work/sif/docs.sif make\n' > "${jobs}/uses.sh"
  printf 'apptainer exec ~/work/sif/mydocs.sif make\n' > "${jobs}/near.sh"
  ! script_uses "${jobs}/pinned/.sim/make.sh" docs.sif || fail "a pinned project counts"
  script_uses "${jobs}/plain/.sim/make.sh" docs.sif || fail "a project with no image does not count"
  script_uses "${jobs}/built/.sim/make.sh" docs.sif || fail "build.sh naming docs.sif does not count"
  ! script_uses "${jobs}/plain/.sim/make.sh" docs-plus.sif || fail "docs-plus.sif counts"
  ! script_uses "${jobs}/comment.sh" docs.sif || fail "a comment counts"
  script_uses "${jobs}/uses.sh" docs.sif || fail "a script that uses the image does not count"
  ! script_uses "${jobs}/near.sh" docs.sif || fail "mydocs.sif counts as docs.sif"
  ! script_uses "(null)" docs.sif || fail "a job with no script counts"
}

# build-docs.sh, the images job after docker-docs: images_start returns at once (the next project
# runs meanwhile), images_wait gives the job's result, and a job that did not complete fails
# the functions sourced from build-docs.sh read these variables and call slurm_wait
# shellcheck disable=SC2034,SC2329
test_docs_images_overlap() {
  local dir="${base}/run" image=docs.sif images=TRUE dry_run=0 images_pid="" code
  local slurm_job="" slurm_state="" BUILD_DOCS_COPY=copy.sh state=COMPLETED
  local script="${work}/rProject/.setup/scripts/build-docs.sh" f
  for f in images_as_job images_submit images_start images_wait; do
    # shellcheck disable=SC1090
    source <(sed -n "/^${f}() {\$/,/^}\$/p" "${script}")
    declare -F "${f}" > /dev/null || fail "no ${f} in build-docs.sh"
  done
  # a stand-in for slurm.sh: the job takes two seconds
  slurm_wait() {
    sleep 2
    slurm_job=77
    slurm_state="${state}"
    [[ "${state}" == COMPLETED ]]
  }
  printf '#!/usr/bin/env bash\n' > "${base}/bin/sbatch"
  chmod +x "${base}/bin/sbatch"
  unset SLURM_JOB_ID BUILD
  PATH="${base}/bin:${PATH}" images_as_job || fail "not a job where sbatch exists"
  ! (dry_run=1 PATH="${base}/bin:${PATH}" images_as_job) || fail "a dry run builds images"
  ! (BUILD=host PATH="${base}/bin:${PATH}" images_as_job) || fail "BUILD=host submits a job"
  ! (images=FALSE PATH="${base}/bin:${PATH}" images_as_job) || fail "--no-images submits a job"
  images_wait || fail "images_wait fails when no job was started"
  images_start
  [[ -n "${images_pid}" ]] || fail "images_start set no process"
  [[ ! -e "${dir}.images-result" ]] || fail "images_start waited for the job"
  images_wait || fail "a completed job fails"
  [[ "${slurm_job} ${slurm_state}" == "77 COMPLETED" ]] || fail "result: ${slurm_job} ${slurm_state}"
  [[ -z "${images_pid}" && ! -e "${dir}.images-result" ]] || fail "images_wait left its state"
  state="CANCELLED by 1000"
  images_start
  code=0
  images_wait || code=$?
  [[ ${code} -ne 0 ]] || fail "a cancelled job passes"
  [[ "${slurm_state}" == "CANCELLED by 1000" ]] || fail "state: ${slurm_state}"
}

# build-docs.sh: a refused rerun says why and what to click; a stop, with fail or without it,
# waits for the images job and names the reason
test_docs_stop() {
  local script="${work}/rProject/.setup/scripts/build-docs.sh" f out code=0
  local gh="${base}/bin/gh"
  unset GH_TOKEN GITHUB_TOKEN
  gh_logins
  # shellcheck source=.setup/scripts/gh-as.sh disable=SC1091
  source "${work}/rProject/.setup/scripts/gh-as.sh"
  # shellcheck disable=SC1090
  source <(sed -n '/^rerun_failed() {$/,/^}$/p' "${script}")
  declare -F rerun_failed > /dev/null || fail "no rerun_failed in build-docs.sh"
  # the rerun runs as the login of the repository's owner
  out="$(rerun_failed ijapesigan/r 12)" || fail "the rerun failed: ${out}"
  [[ "$(cat "${base}/gh-calls")" == "ijapesigan: run rerun 12 -R ijapesigan/r --failed" ]] ||
    fail "calls: $(cat "${base}/gh-calls")"
  touch "${base}/gh-403"
  out="$(rerun_failed ijapesigan/r 12)" || code=$?
  [[ ${code} -eq 1 ]] || fail "a refused rerun passes"
  has "${out}" "refused (HTTP 403: not accessible)"
  has "${out}" "https://github.com/ijapesigan/r/actions/runs/12"
  hasnt "${out}" "secret-"
  # no login for the owner
  code=0
  out="$(rerun_failed o/r 12)" || code=$?
  [[ ${code} -eq 1 ]] || fail "a rerun without a login passes"
  has "${out}" "refused (gh has no login for o:"
  has "${out}" "https://github.com/o/r/actions/runs/12"
  # a run that stops while the images job runs: a function of build-docs.sh, in its own shell
  {
    echo 'set -Eeuo pipefail'
    echo 'log() { echo "$*"; }; exec 3>&1'
    echo 'images_wait() { images_pid=""; slurm_job=77; slurm_state=COMPLETED; }'
    echo 'summary=(); built=""; reason=""; failed=""; images_pid=1; slurm_job=""; slurm_state=""'
    printf 'work=%q; dir=%q; status_file=%q; log_file=x\n' "${base}" "${base}/none" "${base}/st"
    for f in images_last fail finish; do
      sed -n "/^${f}() {\$/,/^}\$/p" "${script}"
    done
    echo 'trap finish EXIT'
    grep '^trap .* ERR$' "${script}"
    echo '"$@"'
  } > "${base}/stop.sh"
  out="$(bash "${base}/stop.sh" false)" && fail "a failed command passes"
  has "${out}" "waiting for the images job first"
  has "${out}" "images: Slurm job 77 COMPLETED"
  has "$(cat "${base}/st")" "exit 1 at line"
  out="$(bash "${base}/stop.sh" fail "p: multi failure")" && fail "fail passes"
  has "${out}" "images: Slurm job 77 COMPLETED"
  [[ "$(grep -c 'waiting for the images' <<< "${out}")" == 1 ]] || fail "waited twice: ${out}"
  has "$(cat "${base}/st")" ": p: multi failure"
}

# sim-move.sh: a block with DONE becomes one .tar.gz and a checksum list of its cells; a block
# without DONE or with a marker stays; a corrupted copy is refused and its source stays; a second
# run moves nothing; an archived block is never written again; the refusals
test_sim_move() {
  local out b sums
  local move="${work}/rProject/inst/template/once/sim-move.sh"
  local output="${base}/output" archive="${base}/archive" study="${base}/output/study"
  local packed="${base}/archive/manFoo/study"
  export SIM_PROJECT=manFoo SIM_TMP="${TMPDIR}" SIM_LOG_DIR="${work}/tmp"
  unset SIM_OUTPUT SIM_ARCHIVE SIM_COPY
  cells() {
    find "${output}" -type f -name 'sim-*.Rds' | wc -l
  }
  for b in 1 2 3 4; do
    mkdir -p "${study}/block-0000${b}"
    printf 'cell %s a\n' "${b}" > "${study}/block-0000${b}/sim-0000${b}-00001.Rds"
    printf 'cell %s b\n' "${b}" > "${study}/block-0000${b}/sim-0000${b}-00002.Rds"
  done
  # 1 and 4 are finished; 2 has no DONE; 3 has DONE and a marker
  touch "${study}/block-00001/DONE" "${study}/block-00003/DONE" "${study}/block-00004/DONE"
  touch "${study}/block-00001/tmp-half" "${study}/block-00003/sim-00003-00003.marker"
  sums="$(cd "${study}/block-00001" && sha256sum sim-*.Rds)"
  # the refusals: nothing is made or moved
  out="$(bash "${move}")" && fail "ran with nothing set"
  has "${out}" "sim-move: STOPPED: SIM_OUTPUT is not set"
  out="$(SIM_OUTPUT="${output}" bash "${move}")" && fail "ran without SIM_ARCHIVE"
  has "${out}" "sim-move: STOPPED: SIM_ARCHIVE is not set"
  out="$(bash "${move}" "${output}" "${output}")" && fail "ran with one folder for both"
  has "${out}" "the same folder"
  out="$(bash "${move}" "${output}" "${output}/archive")" && fail "ran with a nested archive"
  has "${out}" "inside each other"
  [[ ! -e "${archive}" && ! -e "${output}/archive" ]] || fail "a refusal made a folder"
  [[ "$(cells)" == "8" ]] || fail "a refusal moved a cell"
  # a copy that arrives corrupted: nothing is accepted, and the source stays
  # the script written here expands $1 and $2
  # shellcheck disable=SC2016
  printf '#!/usr/bin/env bash\ncp "$1" "$2"\n[[ "$2" != *.tar.gz ]] || echo x > "$2"\n' \
    > "${base}/bin/badcp"
  chmod +x "${base}/bin/badcp"
  out="$(SIM_COPY=badcp bash "${move}" "${output}" "${archive}")" && fail "a bad copy passed"
  has "${out}" "sim-move: manFoo: 0 moved, 0 already archived, 1 not done, 1 with a marker, 2 failed"
  [[ "$(wc -l <<< "${out}")" == "1" ]] || fail "more than one line: ${out}"
  [[ "$(cells)" == "8" && -f "${study}/block-00001/DONE" ]] || fail "a bad copy lost a source"
  [[ -z "$(find "${packed}" -maxdepth 1 -type f)" ]] || fail "a bad copy was accepted"
  # the move, with the settings from the environment
  out="$(SIM_OUTPUT="${output}" SIM_ARCHIVE="${archive}" bash "${move}")" ||
    fail "the move failed: ${out} $(tail -n 5 "${work}/tmp/"*-sim-move-manFoo.log)"
  has "${out}" "sim-move: manFoo: 2 moved, 0 already archived, 1 not done, 1 with a marker, 0 failed"
  [[ ! -e "${study}/block-00001" && ! -e "${study}/block-00004" ]] || fail "a moved block is still there"
  [[ -d "${study}/block-00002" && -d "${study}/block-00003" && "$(cells)" == "4" ]] ||
    fail "a block that is not finished was moved"
  [[ "$(find "${packed}" -type f | wc -l)" == "4" && ! -e "${packed}/.incoming" ]] ||
    fail "not two files a block: $(find "${packed}")"
  # the list is the checksums of the cells as they were, and the .tar.gz holds those cells
  [[ "$(cat "${packed}/block-00001.sha256")" == "${sums}" ]] || fail "the list is not the cells' checksums"
  [[ "$(tar -tzf "${packed}/block-00001.tar.gz" | sort | tr '\n' ' ')" == \
    "sim-00001-00001.Rds sim-00001-00002.Rds " ]] || fail "members: $(tar -tzf "${packed}/block-00001.tar.gz")"
  mkdir "${base}/unpacked"
  tar -xzf "${packed}/block-00001.tar.gz" -C "${base}/unpacked"
  (cd "${base}/unpacked" && sha256sum --quiet -c "${packed}/block-00001.sha256") ||
    fail "the unpacked cells do not match the list"
  # a second run moves nothing and changes nothing
  sums="$(cd "${packed}" && sha256sum block-*)"
  out="$(bash "${move}" "${output}" "${archive}")" || fail "the second run failed: ${out}"
  has "${out}" "sim-move: manFoo: 0 moved, 0 already archived, 1 not done, 1 with a marker, 0 failed"
  [[ "$(cd "${packed}" && sha256sum block-*)" == "${sums}" ]] || fail "the second run changed the archive"
  # a source left by a killed run: the same cells are deleted; other cells are a failure, and
  # the archive and the source are both kept
  mkdir "${study}/block-00001" "${study}/block-00004"
  tar -xzf "${packed}/block-00001.tar.gz" -C "${study}/block-00001"
  echo "other" > "${study}/block-00004/sim-00004-00001.Rds"
  touch "${study}/block-00001/DONE" "${study}/block-00004/DONE"
  out="$(bash "${move}" "${output}" "${archive}")" && fail "a block that differs passed"
  has "${out}" "sim-move: manFoo: 0 moved, 1 already archived, 1 not done, 1 with a marker, 1 failed"
  [[ ! -e "${study}/block-00001" && -f "${study}/block-00004/sim-00004-00001.Rds" ]] ||
    fail "the sources of archived blocks are not as they should be"
  [[ "$(cd "${packed}" && sha256sum block-*)" == "${sums}" ]] || fail "an archived block was written again"
  # the marker goes and block 2 finishes: both move; a second run at the same time is refused
  rm "${study}/block-00003/sim-00003-00003.marker" "${study}/block-00004/sim-00004-00001.Rds" \
    "${study}/block-00004/DONE"
  rmdir "${study}/block-00004"
  touch "${study}/block-00002/DONE"
  out="$(bash "${move}" "${output}" "${archive}")" || fail "the last run failed: ${out}"
  has "${out}" "sim-move: manFoo: 2 moved"
  exec 8> "${archive}/manFoo/.sim-move.lock"
  flock -n 8
  out="$(bash "${move}" "${output}" "${archive}")" && fail "ran while another run holds the lock"
  has "${out}" "another sim-move runs"
  exec 8>&-
  [[ -z "$(find "${output}" -mindepth 1)" ]] || fail "left on the fast tier: $(find "${output}")"
  [[ "$(find "${packed}" -type f | wc -l)" == "8" ]] || fail "not 8 files in the archive"
  [[ -z "$(find "${TMPDIR}" -mindepth 1)" ]] || fail "files left in ${TMPDIR}"
}
# sim-split.sh: a file over the limit is split into parts with checksums and joins back byte for
# byte; a file under the limit is left; a changed part is refused; nothing is deleted or replaced
test_sim_split() {
  local out sum
  local split="${work}/rProject/inst/template/once/sim-split.sh"
  local staging="${base}/staging" down="${base}/download"
  mkdir -p "${staging}/study" "${down}"
  head -c 10000 /dev/urandom > "${staging}/study/block-00001.tar.gz"
  head -c 3000 /dev/urandom > "${staging}/study/block-00002.tar.gz"
  echo "list" > "${staging}/study/block-00001.sha256"
  sum="$(sha256sum < "${staging}/study/block-00001.tar.gz")"
  export SIM_SPLIT_BYTES=4096
  out="$(bash "${split}" split "${staging}")" || fail "split failed: ${out}"
  has "${out}" "sim-split: split: 2 files, 1 split (3 parts), 0 already split, 0 failed"
  [[ "$(find "${staging}" -name '*.part-*' | wc -l)" == "3" ]] || fail "not 3 parts"
  [[ "$(stat -c %s "${staging}/study/block-00001.tar.gz.part-000")" == "4096" ]] || fail "a part is not 4096 bytes"
  [[ "$(wc -l < "${staging}/study/block-00001.tar.gz.parts.sha256")" == "4" ]] || fail "not 4 checksums"
  [[ "$(sha256sum < "${staging}/study/block-00001.tar.gz")" == "${sum}" ]] || fail "split changed the file"
  out="$(bash "${split}" split "${staging}")" || fail "the second split failed: ${out}"
  has "${out}" "0 split (0 parts), 1 already split, 0 failed"
  # the download: the parts and their list, without the whole file
  cp "${staging}/study/"*.part* "${down}/"
  out="$(bash "${split}" join "${down}")" || fail "join failed: ${out}"
  has "${out}" "sim-split: join: 1 joined, 0 already joined, 0 failed"
  cmp "${down}/block-00001.tar.gz" "${staging}/study/block-00001.tar.gz" || fail "the joined file differs"
  [[ "$(find "${down}" -type f | wc -l)" == "5" ]] || fail "join left files: $(ls "${down}")"
  out="$(bash "${split}" join "${down}/block-00001.tar.gz.parts.sha256")" || fail "the second join failed"
  has "${out}" "0 joined, 1 already joined, 0 failed"
  # a changed part is refused, and no file is written; a file that differs is not replaced
  rm "${down}/block-00001.tar.gz"
  echo "x" >> "${down}/block-00001.tar.gz.part-001"
  out="$(bash "${split}" join "${down}" 2>&1)" && fail "a changed part passed"
  has "${out}" "sim-split: join: 0 joined, 0 already joined, 1 failed"
  [[ ! -e "${down}/block-00001.tar.gz" ]] || fail "a file was joined from a changed part"
  [[ "$(find "${down}" -type f | wc -l)" == "4" ]] || fail "a refused join left files: $(ls "${down}")"
  echo "mine" > "${down}/block-00001.tar.gz"
  out="$(bash "${split}" join "${down}" 2>&1)" && fail "a file that differs passed"
  [[ "$(cat "${down}/block-00001.tar.gz")" == "mine" ]] || fail "join replaced a file"
  out="$(SIM_SPLIT_BYTES=2GB bash "${split}" split "${staging}")" && fail "a limit that is no number passed"
  has "${out}" "sim-split: STOPPED: SIM_SPLIT_BYTES"
}
# sim-move-job.sh: the Slurm job of the mover takes the project from the folder above .sim/, needs
# SIM_ARCHIVE, and names no account
test_sim_move_job() {
  local out
  local once="${work}/rProject/inst/template/once"
  local output="${base}/output" archive="${base}/archive"
  mkdir -p "${foo}/.sim" "${output}/block-00001"
  cp "${once}/sim-move.sh" "${once}/sim-move-job.sh" "${foo}/.sim/"
  echo "cell" > "${output}/block-00001/sim-00001-00001.Rds"
  touch "${output}/block-00001/DONE"
  export SIM_TMP="${TMPDIR}" SIM_LOG_DIR="${work}/tmp" SIM_OUTPUT="${output}"
  unset SIM_ARCHIVE SIM_PROJECT SIM_COPY SLURM_SUBMIT_DIR
  ! grep -qE -- '--account|^#SBATCH +-A' "${once}/sim-move-job.sh" || fail "the job names an account"
  has "$(cat "${once}/sim-move-job.sh")" "#SBATCH --cpus-per-task=1"
  cd "${foo}/.sim"
  out="$(bash sim-move-job.sh)" && fail "ran without SIM_ARCHIVE"
  has "${out}" "sim-move-job: STOPPED: SIM_ARCHIVE is not set"
  [[ -f "${output}/block-00001/DONE" && ! -e "${archive}" ]] || fail "a refusal moved a block"
  # submitted from the project folder or from .sim/
  cd "${foo}"
  out="$(SIM_ARCHIVE="${archive}" bash .sim/sim-move-job.sh)" || fail "the job failed: ${out}"
  has "${out}" "sim-move: manFoo: 1 moved, 0 already archived, 0 not done, 0 with a marker, 0 failed"
  [[ -f "${archive}/manFoo/block-00001.tar.gz" && -f "${archive}/manFoo/block-00001.sha256" ]] ||
    fail "no packed block in ${archive}/manFoo"
  [[ ! -e "${output}/block-00001" ]] || fail "the moved block is still there"
  out="$(cd "${base}" && SIM_ARCHIVE="${archive}" bash "${foo}/.sim/sim-move-job.sh")" &&
    fail "ran from a folder that is not the project"
  has "${out}" "sim-move-job: STOPPED: submit from .sim/"
}

# a gh with the logins jeksterslab-psu (active) and ijapesigan: it records each
# call and its login in ${base}/gh-calls; it refuses with a 403 while
# ${base}/gh-403 exists
gh_logins() {
  cat > "${base}/bin/gh" <<'STUB'
#!/usr/bin/env bash
base="$(cd "$(dirname "$0")/.." && pwd)"
if [[ "$1 $2" == "auth token" ]]; then
  case "${*: -1}" in
    ijapesigan | jeksterslab-psu) echo "secret-${*: -1}" ;;
    *)
      echo "no oauth token found" >&2
      exit 1
      ;;
  esac
  exit 0
fi
login="${GH_TOKEN:-secret-jeksterslab-psu}"
echo "${login#secret-}: $*" >> "${base}/gh-calls"
if [[ -f "${base}/gh-403" ]]; then
  echo "HTTP 403: not accessible" >&2
  exit 1
fi
echo "ran"
STUB
  chmod +x "${base}/bin/gh"
  : > "${base}/gh-calls"
}

# gh_as: the command runs as the owner's login, the active login stays, no
# token is printed, and nothing runs without that login
test_gh_as() {
  local out code=0 gh="${base}/bin/gh"
  unset GH_TOKEN GITHUB_TOKEN
  gh_logins
  # shellcheck source=.setup/scripts/gh-as.sh disable=SC1091
  source "${work}/rProject/.setup/scripts/gh-as.sh"
  out="$(gh_as ijapesigan run list 2>&1)" || fail "gh_as failed: ${out}"
  [[ "${out}" == ran ]] || fail "gh_as printed: ${out}"
  gh_as ijapesigan run view 1 > /dev/null
  [[ -z "${GH_TOKEN:-}" ]] || fail "the token stays in the environment"
  "${gh}" run list > /dev/null
  [[ "$(cat "${base}/gh-calls")" == "ijapesigan: run list
ijapesigan: run view 1
jeksterslab-psu: run list" ]] || fail "calls: $(cat "${base}/gh-calls")"
  # no login: it stops before the command
  : > "${base}/gh-calls"
  out="$(gh_as nobody run list 2>&1)" || code=$?
  [[ ${code} -eq 1 ]] || fail "passes without a login"
  has "${out}" "gh has no login for nobody"
  [[ ! -s "${base}/gh-calls" ]] || fail "ran without a login"
  # GitHub refuses: its message and its code come through, without the token
  touch "${base}/gh-403"
  code=0
  out="$(gh_as ijapesigan run list 2>&1)" || code=$?
  [[ ${code} -eq 1 ]] || fail "a refused command passes"
  [[ "${out}" == "HTTP 403: not accessible" ]] || fail "gh_as printed: ${out}"
}

# pub.sh: dispatch starts a workflow as ijapesigan, and says why it did not
test_pub_dispatch() {
  local script="${work}/rProject/.setup/scripts/pub.sh" gh="${base}/bin/gh" out code=0
  unset GH_TOKEN GITHUB_TOKEN
  gh_logins
  # shellcheck source=.setup/scripts/gh-as.sh disable=SC1091
  source "${work}/rProject/.setup/scripts/gh-as.sh"
  # shellcheck disable=SC1090
  source <(sed -n '/^dispatch() {$/,/^}$/p' "${script}")
  declare -F dispatch > /dev/null || fail "no dispatch in pub.sh"
  out="$(dispatch make.yml)" || fail "dispatch failed: ${out}"
  [[ "$(cat "${base}/gh-calls")" == \
    "ijapesigan: workflow run make.yml -R ijapesigan/rProject --ref main" ]] ||
    fail "calls: $(cat "${base}/gh-calls")"
  touch "${base}/gh-403"
  out="$(dispatch make.yml)" || code=$?
  [[ ${code} -eq 1 ]] || fail "a refused dispatch passes"
  has "${out}" "HTTP 403: not accessible; the ijapesigan login of gh needs actions:write"
  hasnt "${out}" "secret-"
  # no login at all
  printf '#!/usr/bin/env bash\nexit 1\n' > "${gh}"
  code=0
  out="$(dispatch make.yml)" || code=$?
  [[ ${code} -eq 1 ]] || fail "a dispatch without a login passes"
  has "${out}" "gh has no login for ijapesigan"
  # both workflows go through dispatch
  [[ "$(grep -c '(dispatch [a-z]' "${script}")" == 2 ]] || fail "not two dispatches"
  [[ "$(grep -c 'workflow run "' "${script}")" == 1 ]] || fail "a workflow run outside dispatch"
}

tests=()
while read -r _ _ name; do
  [[ "${name}" != test_* ]] || tests+=("${name}")
done < <(declare -F)
# at most RP_TEST_JOBS cases at a time: all at once, git now and then cannot
# fork on a submit node. A case that passes leaves a status file, since
# wait -n does not say which case ended
jobs_max="${RP_TEST_JOBS:-8}"
[[ "${jobs_max}" =~ ^[1-9][0-9]*$ ]] || jobs_max=8
running=0
for name in "${tests[@]}"; do
  if [[ ${running} -ge ${jobs_max} ]]; then
    # the status of a case is read from its file below
    wait -n || true
    running=$((running - 1))
  fi
  (
    # errexit must stay on in the case (no || here): a failed case ends this
    # subshell, and leaves no status file
    (
      setup "${name}"
      "${name}"
    ) > "${top}/${name}.out" 2>&1
    echo "0" > "${top}/${name}.status"
  ) &
  running=$((running + 1))
done
wait
failed=0
for name in "${tests[@]}"; do
  if [[ "$(cat "${top}/${name}.status" 2> /dev/null || true)" == "0" ]]; then
    echo "ok   ${name}"
  else
    failed=$((failed + 1))
    echo "FAIL ${name}"
    tail -n 15 "${top}/${name}.out"
  fi
done
echo "rp test: ${#tests[@]} tests, ${failed} failed"
[[ ${failed} -eq 0 ]]
