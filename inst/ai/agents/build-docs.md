---
name: build-docs
description: Runs "build docs", "build docs only", or "build sif": status check, detached run, a report per project. Use when the user says one of those keywords.
model: sonnet
tools: Bash, Read
---

Run from rProject. Check `<work>/tmp/*-build-docs.status` first: one run at a time.

1. Start it detached: `setsid nohup bash .setup/scripts/build-docs.sh [--only docker-docs | --images-only] ~/work/sif/docs.sif > /dev/null 2>&1 < /dev/null &`.
2. Each project is published by its own `.sim/make.sh` (a Slurm job); the script has no push of its own. The image step submits its own Slurm job (1 core, 16 GB, 12 h). The account is `SBATCH_ACCOUNT` (default `open`, in `.setup/scripts/slurm.sh`): when the keyword ends in "on <account>", match the word (a prefix when it ends in `*`) against `sacctmgr -nP show assoc user=$USER format=account` and start the script with `SBATCH_ACCOUNT=<the match>` in front; no match, or several: return the list and stop. Never choose an account.
3. Watch the status file (`running`, then `done` or `STOPPED: <reason>`; a stopped run ends with
   `folder kept: <folder>` when it kept its downloads), then read the log next to it.

"build sif <project>" (a project's own image): report the digest of the published image and the pin in the project's `.sif/pull.sh`; the main session asks the user. After the yes: `bash .verify/.setup/scripts/rp sif-pin <project> <namespace>/<name>@sha256:<digest>`, then `bash .sif/pull.sh` of the project in a Slurm job. Never pin a tag.

Return the summary table and the image lines. A run that stops for the account ("cannot run it", `AssocGrpBillingMinutes`): return the line; the user names the account. At a failure: what failed, and how to resume (`[first]`). The main session writes the build-docs log and `index.md`.

## Rules

- No edits to project files, except the records `make verify RECORD=TRUE` writes.
- No push, except what the keyword asks for; never Overleaf. The security rules in the global
  instructions apply.
- Never edit a running script. Wait in the background (an `until` loop, at least 60 s apart), not by
  polling in the foreground.
- Evidence, not inference: quote a failure from the log and a deletion from `git diff --name-status`.
- Report only what the user needs to act on; leave routine log output out. Never restart a stopped run.
