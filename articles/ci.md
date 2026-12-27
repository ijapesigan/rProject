# Continuous Integration

The public repository of a project runs its checks on GitHub Actions.
[`Template()`](https://ijapesigan.github.io/rProject/reference/Template.md)
writes the workflows from `inst/template/<set>/dot-github/workflows/`:
change them in rProject, never in a project. This vignette lists them,
says which settings a project has, and how a failure is read.

## The workflows

| Workflow | File | Projects | Checks |
|----|----|----|----|
| Make Project | `make.yml` | all | `make project` in the image |
| Make Project (make all) | `make-all.yml` | packages | `make all` in the image |
| R-CMD-check-standard, -full, -oldrel | `check-*.yml` | packages | `R CMD check` on Linux, macOS, Windows, across R versions |
| R Package Test Coverage | `test-coverage.yml` | packages | covr |
| Lint R Package | `lint.yml` | packages, talks | styler, lintr, the house rules; any finding fails |
| Shell Check | `shellcheck.yml` | packages, docker, lib | ShellCheck on every script |
| Non-ASCII Check | `non-ascii-check.yml` | packages, docker | no non-ASCII character in the sources |
| Source Code | `source.yml` | packages | the `src` branch (the built source package) |
| Compile LaTeX | `latex.yml` | packages, talks | the documents, to the `latex` branch |
| Package Website, Quarto Website | `pkgdown-gh-pages.yml`, `quarto-gh-pages.yml` | packages, talks | the sites |
| Docker Build and Push | in the docker template | docker | the image, for every platform |
| r-hub, tiers 1 to 5 | `rhub-*.yml` | packages | CRAN’s flavors, sanitizers, compilers |

Each workflow that uses the image starts with a job that reads the lock,
so a release is checked with the image it was built with. The r-hub
tiers and their badges are in “CI tiers” of
[`vignette("structure")`](https://ijapesigan.github.io/rProject/articles/structure.md).

## Settings a project has

Two fields of `DESCRIPTION` tell the workflows which suggested packages
to leave out. Both take `pak` references, separated by commas or spaces.

| Field | Read by | Use it when |
|----|----|----|
| `Config/rProject/ci-ignore` | the `R CMD check` workflows and the coverage | a package cannot install on some R version (`pkg=?ignore-before-r=x.y.z`) or on any CI system |
| `Config/rProject/rhub-ignore` | the r-hub workflows only | a package cannot install or load in an r-hub container, and works everywhere else |

```text
Config/rProject/rhub-ignore: pdftools=?ignore
```

With either field, the checks run with `_R_CHECK_FORCE_SUGGESTS_=false`.
A package named in `rhub-ignore` is still installed and tested on Linux,
macOS, and Windows, so its tests keep running where they can. The code
that uses a suggested package must stop cleanly without it
([`requireNamespace()`](https://rdrr.io/r/base/ns-load.html)), and its
tests must skip
([`testthat::skip_if_not_installed()`](https://testthat.r-lib.org/reference/skip.html)).

## The same checks before the push

A failure found by CI costs a release, so each check has a local twin
that runs before a send.

| CI | Local |
|----|----|
| Lint R Package | `make lint` (the lint gate: it stops on any finding) |
| R-CMD-check, coverage | `make test`, `make all` |
| Shell Check | `make lint` (rule `sh-check`: it stops on any finding), when the image has ShellCheck |

`lintr` looks up a package’s functions in its installed copy.
`make build` and `make all` therefore run `make installlint` first: it
installs the package in `.library/`, so a function added since the image
was built is known. `make lint` alone does not install; it prints a line
when the installed copy lacks a function.

Three things must agree between a local check and its CI twin: the files
it reads, the version of the checker, and whether a finding stops
anything. For ShellCheck:

- The files: every `*.sh` file and every file without an extension that
  starts with a shell shebang (`.setup/scripts/rp`), `inst/` included,
  each checked on its own as the action does (in one call for every
  file, ShellCheck reports a variable that another file sets in a
  subshell).
- The version: the workflow names it (`version:`, with
  `severity: style`), and it is the version of the image. `make lint`
  reports a workflow whose version is not the image’s (rule `ci-pin`),
  and a test compares the templates.
- A finding stops `make lint`, so it stops a send and a release
  (`release-run.sh` runs `make lint` first).

An image without ShellCheck prints
`sh-check: no shellcheck in this image; CI will run it` and passes.
`LINTR_ERROR_ON_LINT=false` switches the gate off, as it does for
`lintr`.

Silence a finding only where it is, with its reason:

\
`x`` ``<-`` ``Foo``(``)`` ``# nolint: object_usage_linter. Reason: defined by load_all().`

``` bash
# rp-common.sh sets these variables
# shellcheck disable=SC1091,SC2154
```

## Reading a failure

1.  List the runs of the push (`gh run list`), then read only the failed
    log (`gh run view <id> --log-failed`).
2.  Decide whose failure it is.

| Kind | Sign | Action |
|----|----|----|
| The project’s code | a test, a lint, or a ShellCheck finding in a file of the project | fix forward: a change set and a new release |
| The template | the same failure in every project of a type | fix it in rProject, then roll it out |
| A dependency in one container | a package that builds but does not load, in one r-hub image | `Config/rProject/rhub-ignore` |
| Transient | an HTTP 5xx from a remote server, or a job that never got a runner | rerun the job; record it |

The runs of tiers 3 and 4 use `continue-on-error`: their badge stays
green, so their results are read.

A transient failure that comes back is a dependency on the network, and
it is removed: a file that a build fetches every time (a citation style,
a bibliography, a logo) becomes a file of the project. The citation
style is the example:
[`Bib()`](https://ijapesigan.github.io/rProject/reference/Bib.md) writes
`apa.csl` beside each bibliography, the headers say `csl: apa.csl`,
`make lint` reports a `csl:` or `bibliography:` that is a URL
(`csl-remote`), and `make conform FIX=TRUE` rewrites the line.

## Pull requests on a public repository

The public repository is output, rebuilt from the private one at every
release. A pull request there (from a person or from an automated
assistant) is a suggestion: it is read, its change is ported into the
private repository (for a workflow, into the template in rProject), and
the pull request is closed. A branch that the build writes (`src`,
`latex`, `pkgdown`, `quarto`) is never a target: it is rewritten at the
next release.
