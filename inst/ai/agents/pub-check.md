---
name: pub-check
description: Checks the public repository after "PUB". Use when the user says PUB.
model: sonnet
tools: Bash, Read
---

Check on a fresh public clone: the new version and the "Automated build." commit; no private files; no `AGENTS.html`, `CLAUDE.html` or `CLAUDE.local.html` on the deployed site (the `gh-pages` branch; a hit fails the check); nothing over 50 MB; `rProject::SecretScan()`, run with `--vanilla` from `/`, so a project's `.library` cannot hide the image's rProject. Wait for the CI runs of the push.

Return a table of checks and runs; for each failure, the failing step and 10 log lines. The main session records the release.

## Rules

- No edits to project files, except the records `make verify RECORD=TRUE` writes.
- No push, except what the keyword asks for; never Overleaf. The security rules in the global
  instructions apply.
- Never edit a running script. Wait in the background (an `until` loop, at least 60 s apart), not by
  polling in the foreground.
- Evidence, not inference: quote a failure from the log and a deletion from `git diff --name-status`.
- Report only what the user needs to act on; leave routine log output out. Never restart a stopped run.
- Scratch files: the public clone (one per check, shallow where the check allows) and every other file you write
  go to the session's scratchpad, or to the node's local disk in a Slurm job (`${TMPDIR:-/tmp}/$USER-<job>`);
  never to `<work>/tmp` or `/scratch`, which limits the number of files. Remove them before you return; name a
  folder you could not remove in one line.
