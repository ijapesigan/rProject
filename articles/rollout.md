# Rolling a New rProject Out to Projects

A release of rProject changes the template: the `Makefile`, the make
scripts, the workflows. Each project takes it with `make upgrade`,
checks itself, and sends the result. Done for every project at once,
that is a rollout.

## One project

``` bash
make upgrade     # the newest public rProject into .library
make project     # the template's files; restores the lock
make conform     # the project against the standard
make lint
make test        # where the project has tests
```

followed by a log and `send.sh`, as for any change set
([`vignette("changeset")`](https://ijapesigan.github.io/rProject/articles/changeset.md)).

`make upgrade` installs the public rProject, so a version must be
published (“build rProject”) before any project can take it.

**A project with a lock.** A published project has
`.setup/scripts/rproject.lock`, and `make project` restores what the
lock names. An upgrade run by a project’s old scripts does not rewrite
the lock, so the next `make project` would bring the old rProject back.
When the lock still names the old version after the first upgrade, run
`make upgrade` once more: the new scripts write the lock.

## Many projects

One job per project, from the pull to the send, a few at a time:

1.  **Preflight.** The host can reach the private repository; the folder
    is at the pushed state.
2.  **Hold on unsent work.** Files that differ from the pushed state,
    other than what the template writes, are the user’s: the project is
    held and they are listed.
3.  **Upgrade and checks**, as above.
4.  **Records.** The mirror’s address (`.setup/repo/private-mirror.md`),
    and `none` in `.setup/repo/private-overleaf.md` for a type that
    keeps no Overleaf mirror
    ([`vignette("repositories")`](https://ijapesigan.github.io/rProject/articles/repositories.md)).
5.  **Log and send.** One line per project in a results file: `ok` with
    the SHA, or `HELD` with the reason.

Jobs whose projects share files do not run together, and nothing runs on
a submit node.

## What holds a project

A held project is not forced. The rollout reports it and moves on.

| Reason | Example | Resolution |
|----|----|----|
| The user’s unsent work | a result file, a script in progress | the user sends or discards it; rerun |
| The log would delete files | a file in the private repository that the folder lacks | restore it locally, or confirm the deletion |
| A failed check in the project | a lint finding, a failing test | fix it in the project, as its own change set |
| A failed verify after the push | long lines in a private R script | wrap the lines; a fix-up |
| A missing dependency | a package version the image lacks | add it to the image, then rerun |
| Transient | no route to the host from one node, a refused connection | rerun |

A restyle by `make lint` is not a reason to hold: it is sent with the
upgrade.

## After the rollout

- Each sent project that keeps an Overleaf mirror needs “Pull GitHub
  changes into Overleaf”.
- The held projects are listed once, with what each needs.
- “build docs” follows, so that the images hold the new rProject.
- A project that was left out on purpose (work in progress, a submission
  under review) is named in the handoff and upgraded with its next
  change set.
