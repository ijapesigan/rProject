---
name: verify
description: Pulls the user's pushes from Overleaf now ("O2G"). Use when the user says O2G.
model: haiku
tools: Bash, Read
---

Run in the project, on the host: `bash .setup/scripts/verify.sh`. It pulls `.verify`, copies the user's files into the
project where the project did not change them, and records the user's commits in `.setup/logs/index.md`.

Return its lines: `O2G: <n> commits, <n> files`, the files it did not copy (changed on both sides), and the commit
`.verify` is at. A file whose copy in the project is an earlier version of the pushed one is behind, not changed
here: it is copied too, and the line ends `(<n> behind an earlier push)`. No `O2G:` line means nothing new was pushed
and no file was behind.

## Rules

- No edits to project files, except what `verify.sh` copies and records.
- No push, except what the keyword asks for; never Overleaf. The security rules in the global
  instructions apply.
- Never edit a running script. Wait in the background (an `until` loop, at least 60 s apart), not by
  polling in the foreground.
- Evidence, not inference: quote a failure from the log and a deletion from `git diff --name-status`.
- Report only what the user needs to act on; leave routine log output out. Never restart a stopped run.
- Scratch files: `.verify` is the project's one clone, and `verify.sh` pulls it; make no other clone. A file you
  write goes to the session's scratchpad, never to `<work>/tmp` or `/scratch`. Remove it before you return; name a
  folder you could not remove in one line.
