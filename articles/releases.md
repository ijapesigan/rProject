# Publishing: from a Verified Push to a Public Release

A public release is built from the private repository, by a script, on
the user’s word. Nothing is published by hand. This vignette covers the
one script every project has (`.sim/make.sh`), the keywords that run it
across projects, and the check that follows a release.

## The rule

- A public repository is pushed only by the project’s `.sim/make.sh`.
- It runs only when the user says so: “build rProject”, “build docs”,
  “pub ”, “build lib”, or a plain request to run `make.sh` in a project.
- When `make.sh` cannot publish, the agent reports why and stops.
- “PUB” is the check after a public push, not a request to push.

## One project: `.sim/make.sh`

``` bash
sbatch .sim/make.sh        # where the machine has Slurm (from .sim/)
bash .sim/make.sh          # elsewhere
```

`make.sh` runs `make project` (settings, the template’s files, the
lock), then `make release`: `make all`, the secret scan, and
`make auto`, stopping at the first failure.

| Variable | Effect |
|----|----|
| `PUSH=0` | build and check only; no push |
| `FRESH=1` | publish the pushed private state, from a fresh download, not the folder |
| `CLEAN=1` | rebuild the package, the documents, and the sites from the start; saved results are kept |
| `CLEAN=1 CLEAN_DATA=1` | also run every data script again |
| `SIF=<path>` | the image to use; it always wins |
| `SBATCH_ACCOUNT=<account>` | the Slurm account of the run (“on ” after a keyword) |

`make auto` checks the export before it pushes: the remote is the
project’s public repository, no private file is in it, nothing is over
50 MB, and the secret scan found no token. It then writes
`.setup/scripts/rproject.lock` (see “Reproducible builds” in
[`vignette("structure")`](https://ijapesigan.github.io/rProject/articles/structure.md)).

## rProject itself: “build rProject”

``` bash
bash .setup/scripts/build-rproject.sh <image>
```

1.  The change set is sent and verified, and the row of its verify is
    pushed too (a records fix-up, when the verify was recorded after the
    push).
2.  The script refuses unless the private version is above the public
    one (`--rebuild` allows an equal version, never a lower one).
3.  It downloads the private repository to a throwaway folder and runs
    that copy’s `.sim/make.sh`, as a Slurm job where there is Slurm
    (`BUILD=host` runs it in place).
4.  It prints one line:
    `build-rproject: done; <version> pushed as <sha>, tag v<version>`.

The agent starts it detached, so that it survives a disconnect, and
reads its status file (`<work>/tmp/YYYY-MM-DD-build-rproject.status`:
`running`, then `done` or `STOPPED: <reason>`).

## The docker images: “build docs”

``` bash
bash .setup/scripts/build-docs.sh <image>                  # "build docs"
bash .setup/scripts/build-docs.sh --only docker-docs <image>   # "build docs only"
bash .setup/scripts/build-docs.sh --images-only <image>    # "build sif": no push
```

The list and its order are in `.setup/scripts/build-docs.txt`: the
images build on one another.

| Step, per project | What the script waits for |
|----|----|
| download the private repository; [`Template()`](https://ijapesigan.github.io/rProject/reference/Template.md) when the `Makefile` is missing |  |
| `.sim/make.sh`, as a Slurm job | the public push |
| the public CI: “Make Project” | success |
| the public CI: “Docker Build and Push” | the image, published for every platform |

Only then does the next project start, since its base must exist in the
registry. After `docker-docs`, a Slurm job builds the two local images,
`docs.sif` and `docs-plus.sif`: it stages them outside `~/work`, checks
that each holds the released rProject, and only then moves them into
`~/work/sif`. Nothing of that step is public.

A run that stops says where (`STOPPED: <reason>`) and resumes from a
project: `bash .setup/scripts/build-docs.sh <image> <first>`. One run at
a time: the script refuses a second.

## Sets of projects: “pub ” and “build lib”

``` bash
bash .setup/scripts/pub.sh [--dry-run] <set> [project ...]
```

`<set>` is `lib`, `cran`, `devel`, `docker`, `rproject`, `sif`, or `all`
(docker, lib, devel, cran, then sif, one after another). By default it
builds the projects whose private repository changed a published file
since the public repository’s last commit; `--dry-run` lists them and
stops. “build lib” publishes the reference libraries and then rebuilds
`bib.bib` from them.

## After a release: “PUB”

The check is read-only on the public repository.

| Check | Passes when |
|----|----|
| Version and commit | `main` has the new version and the “Automated build.” commit, tagged `v<version>` |
| Private files | none at any branch tip (`main`, `pkgdown`, `quarto`, `latex`, `src`) or on the site |
| Size | nothing over 50 MB, at the tips or in history |
| Secrets | [`SecretScan()`](https://ijapesigan.github.io/rProject/reference/SecretScan.md) on a fresh public clone finds none |
| CI | the runs the push started; a failure is read from its log |

The result is recorded in the change set’s log under “Public release”
(the version, the commits, the checks, each failed run with its cause)
and in `.setup/logs/index.md`. A failure in the project’s own code is
fixed forward: a new change set, a new version, a new release.
[`vignette("ci")`](https://ijapesigan.github.io/rProject/articles/ci.md)
lists the runs and how to read them.

## Order across projects

When rProject changes, the order is fixed:

1.  rProject: send, verify, “build rProject”, PUB.
2.  The projects: the rollout of the new version
    ([`vignette("rollout")`](https://ijapesigan.github.io/rProject/articles/rollout.md)).
3.  The images: “build docs”, so that `docs.sif` holds the new rProject.

A new rProject is not published while a rollout is running: each
project’s upgrade checks that it received the version the rollout
started with.
