# Changelog

## rProject 0.0.163

Projects work without the folders of the libraries next to them, and a
simulation run can be packed for the data repository (specs
`work-cleanup`, 2027-01-01, and `sim-data`, 2027-01-02).

### Added

- `rp data pack <project> <study> <label>`: `.sim/output/<study>/` as
  one `.tar.gz` with the SHA-256 of each file, checked by unpacking it.
  `rp data unpack` brings the folder back after the same check. Neither
  uploads, removes, or overwrites.

### Changed

- `make linked` and
  [`Verify()`](https://ijapesigan.github.io/rProject/reference/Verify.md):
  a library that is not next to the project is compared with a small
  clone in `<work>/.clones/`, which `verify.sh` makes and refreshes.
- `rp lib-inbox`: when a `lib-*` project of `repos.md` has no folder,
  all `lib-*` are cloned or refreshed in `<work>/.clones/`; one that
  cannot be read stops the scan.
- `make status WRITE=1` keeps the row of a project that has no folder
  here, while its private repository exists.

### Fixed

- [`LibInbox()`](https://ijapesigan.github.io/rProject/reference/LibInbox.md)
  stops when its root holds no `lib-*` folder. It called every file new.
- `rp data get` after a failed first upload says so, and fails. It said
  there was nothing to do.

## rProject 0.0.162

The private repository of a project without Overleaf keeps no file that
`make` writes (spec `work-cleanup`, 2027-01-01).

### Changed

- Where `.setup/repo/private-overleaf.md` is `none` and there is no
  share repository, the private repository keeps only the `Makefile` and
  the `.gitignore` files of the template. The LaTeX preamble,
  `.setup/latex/r-scripts/`, `.setup/load/load.R`, the Quarto pages,
  `latexmkrc`, and `project.Rproj` are written by `make project` and
  `make all`, as in every fresh clone. `bib.bib` stays: nothing writes
  it in a clone, and the vignettes need it. rProject itself does not
  change: its copies are the sources of the template.
- `make log` lists the ones that a private repository still has under
  “Delete”. The send deletes them there; the files stay in the project.
- `make conform` no longer calls a missing tier 1 file a fix in these
  projects.

## rProject 0.0.161

A project type for a website (spec `website-type`, 2026-12-30).

### Added

- Type `website` (a folder named `website` or `*.github.io`): the shared
  layer, `make data`, `make website` (`quarto render`; a warning stops
  it), and `make websitecheck` (the project’s `scripts/check.R`).
  `make all` runs `project`, `lint`, `website`, and `websitecheck`;
  `make release` publishes as in the other public types.
- Its workflow, `website.yml`, renders the site in the image of the
  lock, checks it, and deploys it to the branch `gh-pages`.
- `styles/psu.scss` (the talks’ web palette) and `styles/psu-dark.scss`
  (its dark version).

### Changed

- [`Verify()`](https://ijapesigan.github.io/rProject/reference/Verify.md)
  and [`Log()`](https://ijapesigan.github.io/rProject/reference/Log.md)
  leave out `_site/`, the rendered website.

## rProject 0.0.160

`make log` and `make fixup` list only the files of the change (spec
`fixup-file-list`, 2026-12-28).

### Added

- [`Log()`](https://ijapesigan.github.io/rProject/reference/Log.md) and
  [`FixUp()`](https://ijapesigan.github.io/rProject/reference/FixUp.md)
  print the number of files listed, by folder, and warn when the list is
  unusually long: more than 100 files for a change set, 50 for a fix-up.
- A fix-up names the files that were last modified before the last push
  of its log under “Differed before the last push (not sent)”.
- A new file in `.setup/data-private/` goes under “New in
  .setup/data-private/ (not sent until confirmed)”. To send it, move its
  line under “New”; `make log UPDATE=TRUE` keeps it there.

### Changed

- The run output of simulations (`.sim/output/`, `.sim/logs/`) is never
  listed, reported as an unlisted change, or counted by
  [`SizeCheck()`](https://ijapesigan.github.io/rProject/reference/SizeCheck.md),
  and
  [`Send()`](https://ijapesigan.github.io/rProject/reference/Send.md)
  leaves it out when an older log lists it. A file there that is
  committed in the private repository is still compared; when it is
  missing here, it is never a deletion.

### Fixed

- “- none” in a file list is an empty list, as “- (none)” is.
  [`Send()`](https://ijapesigan.github.io/rProject/reference/Send.md)
  stopped with “Listed but not found: none”.

## rProject 0.0.159

The lint of a fresh clone reads the package’s own functions (spec
`install-before-lint`, 2026-12-27).

### Added

- `make installlint` installs the package in the project’s `.library/`.
  `make build` and `make all` (so `make push` and `make release` too)
  run it before the lint: `lintr` looks up a package’s functions in its
  installed copy, and the image’s copy lacks what was added since the
  image was built. It does not run `make clean`.
- [`Lint()`](https://ijapesigan.github.io/rProject/reference/Lint.md)
  says so when the installed copy lacks a function that `R/` defines.

### Changed

- `make-install.R` takes the library to install in as an optional second
  argument.

## rProject 0.0.158

What was left of the specs `pub-local` and `mirror` (2026-12-27).

### Added

- `gh-as.sh`: `gh_as <owner> <arguments>` runs one `gh` command as the
  login of a public repository’s owner. `pub.sh` starts the two
  workflows of the public rProject with it, and `build-docs.sh` reruns
  the failed jobs of an image. The active login does not change, and the
  token is never printed. `rp test`: `test_gh_as`, `test_pub_dispatch`.
- `rp mirror all` pushes every project that is behind its mirror, at
  most four at a time, with one line for each project that was behind or
  failed and a summary line; `rp mirror all --check` only reports.
  `rp test`: `test_mirror_all`, `test_mirror_bounds`.
- `share.sh` pushes the shared commit to the share repository’s mirror
  too, when `.setup/repo/share-mirror.md` has its address. A failed
  mirror push does not fail the share. `rp test`: `test_share_mirror`.
- [`Conform()`](https://ijapesigan.github.io/rProject/reference/Conform.md)
  reports a project without `.setup/repo/private-mirror.md` (rule
  `repo`, `decide`); `none` is accepted.

### Changed

- `rp start` names a mirror that is behind.
- Every remote call of `rp mirror` has a time limit
  (`RP_MIRROR_TIMEOUT`). `rp mirror --check` does not fetch, and says
  STOPPED (not “behind”) when the mirror does not answer.

## rProject 0.0.157

What the public release of 0.0.156 and “build docs” (2026-12-27) showed.

### Fixed

- `.LockSha256()`
  ([`Submitted()`](https://ijapesigan.github.io/rProject/reference/Submitted.md),
  [`Lock()`](https://ijapesigan.github.io/rProject/reference/Lock.md))
  uses [`tools::sha256sum()`](https://rdrr.io/r/tools/sha256sum.html).
  On Windows, the `sha256sum` program did not give a plain sum, so the
  README of a submitted round had none. R older than 4.5.0 still runs
  the program.
- [`Test()`](https://ijapesigan.github.io/rProject/reference/Test.md)
  (`make test`) stopped with “subscript out of bounds” in a project with
  a test file named `test.R`: the names of the files now follow
  testthat’s own rule.
- The test of the ShellCheck version in the workflow templates runs only
  in an Apptainer image: a CI runner has a ShellCheck of its own (Linux
  ARM: 0.9.0).
- `build-docs.sh`: when GitHub refuses the rerun of a failed image, the
  run stops with the reason and the link to click; a run that stops on
  any failed command names it and waits for the images job first, as its
  header says. `rp test`: `test_docs_stop`.

### Changed

- The workflow `shellcheck.yml` (types `cran`, `docker`, `lib`) names
  ShellCheck `v0.12.0`, the version now in `docs.sif`.

## rProject 0.0.156

Small changes the audit of three specs named (2026-12-26).

### Changed

- [`Linked()`](https://ijapesigan.github.io/rProject/reference/Linked.md)
  (`make linked`) and the “Linked files” check of
  [`Verify()`](https://ijapesigan.github.io/rProject/reference/Verify.md)
  compare the copies in `.setup/r-dependencies/<lib>/` with the pushed
  state of each library, its `.verify` clone. The clone of the retired
  `functions` repository next to the project, and
  `.setup/repo/functions.md`, are not read any more
  (`.LinkedFunctions()` is gone). A library without a `.verify` clone is
  `not checked`. `FUNCTIONS=<path>` still names another folder.
- A review stays on the machine in three more places:
  [`SharePull()`](https://ijapesigan.github.io/rProject/reference/SharePull.md),
  `share.sh`, and `pub.sh` stop
  ([`Send()`](https://ijapesigan.github.io/rProject/reference/Send.md),
  [`Share()`](https://ijapesigan.github.io/rProject/reference/Share.md),
  [`Public()`](https://ijapesigan.github.io/rProject/reference/Public.md),
  [`Verify()`](https://ijapesigan.github.io/rProject/reference/Verify.md),
  and `verify.sh` did already). `pub.sh` also stops for a project whose
  `public-github.md` is `none`, whatever `repos.md` says. `rp test`:
  `test_local_only`.
- [`Quarto()`](https://ijapesigan.github.io/rProject/reference/Quarto.md)
  without a `bib.bib`: the message names `make bibrproject` and
  rProject, not the rProject Overleaf project.

## rProject 0.0.155

`make lint` stops on a ShellCheck finding (spec
`2026-12-25-shellcheck-gate`). The public “Shell Check” run failed at
0.0.143 and 0.0.148 on findings the local check did not stop on; each
cost a release.

### Changed

- `.LintShCheck()` (rule `sh-check`): a finding is an error, so
  [`Lint()`](https://ijapesigan.github.io/rProject/reference/Lint.md)
  stops, in every project that has shell scripts.
  `LINTR_ERROR_ON_LINT=false` makes it a warning again. An image without
  ShellCheck prints one line
  (`sh-check: no shellcheck in this image; CI will run it`) and passes.
- The files are the ones the public run reads (`.LintShFiles()`): every
  `*.sh` file and every file without an extension that starts with a
  shell shebang (`.setup/scripts/rp`), `inst/` included (the template
  copies); not `.verify/`, `.library/`, `.git/`.
- Each file is checked in its own call, at severity `style`, as the
  action does. In one call for every file, ShellCheck 0.11.0 reported 13
  false SC2031 in `build-docs.sh`, `build-rproject.sh`, and `pub.sh` (a
  variable another file sets in a subshell).
- The workflow `shellcheck.yml` (types `cran`, `docker`, `lib`) names
  the version (`version: v0.11.0`, the one in `docs.sif`) and
  `severity: style`. Until now the action took the newest ShellCheck.
- `.LintCiPin()` (rule `ci-pin`, `.LintCiPinSh()`): a “Shell Check”
  workflow whose `version:` is not the version of the image’s
  `shellcheck`, or that has none.
- [`vignette("ci")`](https://ijapesigan.github.io/rProject/articles/ci.md)
  and
  [`vignette("changeset")`](https://ijapesigan.github.io/rProject/articles/changeset.md):
  the local twin of “Shell Check” is `make lint`.
- `build-docs.sh`: the Slurm job of `docs.sif` and `docs-plus.sif`
  starts right after docker-docs, and the projects listed after it
  (docker-rocker) are published while it runs (spec
  `2026-12-26-build-docs-depends`, design 2; about 9 of 149 minutes). A
  later project that fails is reported after the images. `rp test`:
  `test_docs_images_overlap`.

### Not built

- The version in the workflow templates stays `v0.11.0` until the image
  has ShellCheck 0.12.0: it is a release binary in `docker-007-dev` now
  (`scripts/shellcheck.sh`, private; public with the next “build docs”),
  and no longer in the apt list of `docker-docs`.

## rProject 0.0.154

The files of a submitted round are archived (spec
`2026-12-26-submitted-archive`, part B).

### Added

- [`Submitted()`](https://ijapesigan.github.io/rProject/reference/Submitted.md)
  (`make submitted ROUND=<name> [FILE=<stem>] [JOURNAL=<name>] [ID=<number>]`):
  copies what a journal receives from `.setup/latex/clean/` (generated;
  on the machine only) into `.setup/submitted/YYYY-MM-DD-<round>/`: for
  every document with a clean copy (or those in `FILE`), the clean PDF,
  the tracked PDF, and the zip. `README.md` there names the private
  commit and the sources that differ from it, the share commit of each
  document (`.setup/repo/share-state.tsv`), the image and the rProject
  version of the lock, and the SHA-256 of each file.
- It leaves out a tracked PDF that has the same content as the clean PDF
  (a supplement or a letter without tracked changes; the same file but
  for its dates, as `.VerifyPdfSame()` reads it, or the same text by
  `pdftotext`), and the README says so.
- It refuses, before it copies anything: a clean PDF older than its
  source, a zip that is missing or older than the clean copy
  ([`Share()`](https://ijapesigan.github.io/rProject/reference/Share.md)
  rewrites the clean copy without the zip: run `make latexclean`),
  unported edits in the share repository, a round whose folder exists (a
  round is final; a correction is a new round), and a file over 50 MB.
  It warns when the sources differ from the private commit and when the
  share repository is behind the private commit.
- `.setup/submitted/` is a standard private folder of `man` projects
  (`folders.tsv`,
  [`Tree()`](https://ijapesigan.github.io/rProject/reference/Tree.md)):
  the template `.gitignore` files exclude it from the public export,
  [`Verify()`](https://ijapesigan.github.io/rProject/reference/Verify.md)
  compares it, and `send.sh` sends it. A `man` project whose own root
  `.gitignore` does not list it gets the `gitignore-private` row of
  [`Conform()`](https://ijapesigan.github.io/rProject/reference/Conform.md).
  `make lint` does not read the folder.
- The keyword “submitted ” (`keywords.md`), the manuscript section of
  `AGENTS.md`, the make tables, and
  [`vignette("structure")`](https://ijapesigan.github.io/rProject/articles/structure.md).

### Changed

- `.ShareChanged()`: the “unported edits” test of
  [`Share()`](https://ijapesigan.github.io/rProject/reference/Share.md),
  taken out so
  [`Submitted()`](https://ijapesigan.github.io/rProject/reference/Submitted.md)
  uses the same one.
- `rp audit --write` fills in the row of `.setup/latex/clean` in
  `.setup/repo/local-only.tsv` (`generated`, “make latexclean; submitted
  copies in .setup/submitted/”) where it wrote `unknown` and `TODO`.

## rProject 0.0.153

The PDFs of a shared document are in `<stem>/pdf/` (spec
`2026-12-26-submitted-archive`, part A; the user: “Put the pdf in pdf
folder not in word.”).

### Changed

- [`Share()`](https://ijapesigan.github.io/rProject/reference/Share.md)
  always writes `<stem>/pdf/` in the share repository: the clean PDF
  (`<stem>.pdf`), the reference copy of the document for every
  co-author, and the tracked PDF (`<stem>-tracked.pdf`) when the
  document has tracked changes. They come from the clean copy
  (`.setup/latex/clean/<stem>/`), so
  [`Share()`](https://ijapesigan.github.io/rProject/reference/Share.md)
  now runs
  [`LatexClean()`](https://ijapesigan.github.io/rProject/reference/LatexClean.md)
  with the tracked view (one more compilation for such a document) and
  stops when the clean copy has no PDF. `<stem>/word/` keeps only the
  `.docx`, and `share.sh <image> <stem> noword` still shares the PDFs
  (it shared none before).
- `pdf/` is not an edit to port: the “unported edits” check of
  [`Share()`](https://ijapesigan.github.io/rProject/reference/Share.md)
  and the log, the diff, and `new/` of
  [`SharePull()`](https://ijapesigan.github.io/rProject/reference/SharePull.md)
  leave it out, as they leave `word/` out (`.ShareExclude()`).
- The first share of a document with this layout removes
  `<stem>/word/<stem>.pdf` from the share repository, in the same
  commit. A project needs `make upgrade` and one share per document;
  nothing in the project’s own folders moves.

### Not built

- Part B of the spec (`make submitted ROUND=<name>`, the archive of a
  journal round in `.setup/submitted/`) is approved and waits for the
  user’s word.

## rProject 0.0.152

The citation style is a local file (spec `2026-12-26-csl-local`). The
“Source Code” run of 0.0.151 failed on an HTTP 503 while pandoc fetched
`apa.csl` from GitHub, so the `src` branch stayed at 0.0.149 and the
r-hub runs did not test `Config/rProject/rhub-ignore`.

### Added

- `inst/csl/apa.csl`: the APA 7 style of the Citation Style Language
  project (CC BY-SA 3.0; the source commit and the one change, two
  characters written as XML entities so the file is ASCII, are in
  `inst/csl/README.md`).
- [`Bib()`](https://ijapesigan.github.io/rProject/reference/Bib.md)
  copies it beside each bibliography, as `vignettes/apa.csl` and
  `.setup/quarto/bib/apa.csl` (`.BibCsl()`); `Readme()`,
  [`Site()`](https://ijapesigan.github.io/rProject/reference/Site.md),
  and
  [`Quarto()`](https://ijapesigan.github.io/rProject/reference/Quarto.md)
  put it where they render. A vignette, the README, and the Quarto site
  now say `csl: apa.csl` (`csl: .setup/quarto/bib/apa.csl` in
  `_quarto.yml`) and render without the network. Both copies are
  generated files:
  [`Verify()`](https://ijapesigan.github.io/rProject/reference/Verify.md)
  and
  [`Conform()`](https://ijapesigan.github.io/rProject/reference/Conform.md)
  skip them.
- [`Conform()`](https://ijapesigan.github.io/rProject/reference/Conform.md):
  the rule `csl-remote`. A `csl:` line that is a URL is a `fix` row
  where it is the APA style in a vignette, its `.Rmd.orig` source,
  `.setup/readme/README.Rmd`, or `.setup/quarto/_quarto.yml`, and a
  `decide` row anywhere else.
  [`ConformFix()`](https://ijapesigan.github.io/rProject/reference/ConformFix.md)
  (`make conform FIX=TRUE`) rewrites the line, lists the file as edited,
  and puts it in the log; it is the one fix that edits a file. A
  precompiled vignette and its source are both rewritten, so nothing has
  to be rebuilt for the line.
- `make lint`: the house check `csl-remote` (`.LintRmdCsl()`, a
  warning): a `csl:` or `bibliography:` that is a URL in an `.Rmd`,
  `.Rmd.orig`, `.qmd`, or `_quarto.yml` file.

### Changed

- `.LatexWordCsl()` (the Word copy of a manuscript) uses the shipped
  style first and the one of TeX Live second, so the citations are APA
  on a machine whose TeX has no `apa.csl`.
- [`vignette("ci")`](https://ijapesigan.github.io/rProject/articles/ci.md):
  a remote file read at build time is not a transient failure to rerun
  forever; the style is the example.

## rProject 0.0.151

Lessons of a fresh build of manEmotionMultipleTimescales (spec
`2026-12-26-emo-lessons`).

### Added

- `make lint`: the house check `md-equation` (`.LintMdEquation()`, a
  warning). A bare `\begin{equation}`, `align`, `gather`, or `multline`
  in an `.Rmd`, `.Rmd.orig`, `.qmd`, or `.md` file, outside `$$ ... $$`
  and outside a code block, breaks KaTeX on the pkgdown site: the first
  equation is blank and the inline math after it stays raw. The math
  guide and the Markdown guide say so: in R Markdown and Markdown a
  display equation is `$$ ... $$`; `equation` is for `.Rtex` and `.tex`.
- `.sim/make.sh`: `CLEAN_DATA_FILES`, the project’s own line (like
  `--mem` and `--time`;
  [`Conform()`](https://ijapesigan.github.io/rProject/reference/Conform.md)
  ignores its value): more outputs of the data scripts that
  `CLEAN_DATA=1` removes and lists, for what a script writes outside
  `results/`. Nothing outside the project is removed. The header says
  where the rProject of a build comes from (the lock, not the image) and
  what to do while another job pulls the image of a new pin.
- `verify.sh`: the pushed `.setup/todo/todo.txt` replaces the
  placeholder of
  [`AI()`](https://ijapesigan.github.io/rProject/reference/AI.md) (the
  one line `TODO`) here (“1 to-do list”).

### Changed

- `.setup/scripts/rproject.lock` is compared, listed by
  [`Log()`](https://ijapesigan.github.io/rProject/reference/Log.md), and
  sent like `project.R`, so the private repository has the lock of the
  last publication and `FRESH=1` builds from it. `verify.sh` copies a
  lock that is behind an earlier push.
- `rp audit`: the files that are only here are grouped by the highest
  folder that holds no file of the repository, then the deepest folder
  they share; in a folder that holds files of the repository each file
  is its own row (no more row `.setup/latex` for files in
  `.setup/latex/clean/`). A PDF that differs gets the note “PDF: compare
  with Verify()”, and the line counts such files: a rebuilt PDF differs
  in its dates only.
- `.LintMdStrip()` blanks the lines of a `$$ ... $$` block, so an
  equation line that starts with `+` or `*` is no bullet (`md-bullet`);
  the math rules still read the block.

### Fixed

- [`Log()`](https://ijapesigan.github.io/rProject/reference/Log.md) took
  the spec of another topic whose name ends alike (`audit-fixes` took
  `2026-11-30-revision-audit-fixes.md`): the spec is
  `YYYY-MM-DD-<topic>.md`, as the log is.
- [`SizeCheck()`](https://ijapesigan.github.io/rProject/reference/SizeCheck.md)
  counted the output of the Slurm jobs (`.sim/*.out`, `.sim/*.err`),
  which is never sent.

## rProject 0.0.150

### Added

- `Config/rProject/rhub-ignore` in `DESCRIPTION`: pak references
  (`pkg=?ignore`) for suggested packages that an r-hub container cannot
  install or load. Only the five r-hub workflow templates read it, so
  the `R CMD check` workflows and the coverage keep the package
  (`Config/rProject/ci-ignore` stays theirs). rProject sets it for
  `pdftools`, which builds but does not load in the `rchk` and
  `debian-clang` containers.
- Vignettes: `changeset` (a change set, from the spec to the send),
  `repositories` (the private repository, the mirror, Overleaf, the
  share repository, the public one), `releases` (`.sim/make.sh`, “build
  rProject”, “build docs”, “pub ”, the PUB check), `ci` (the workflows,
  their settings, reading a failure), and `rollout` (a new rProject in
  every project).

### Changed

- [`vignette("structure")`](https://ijapesigan.github.io/rProject/articles/structure.md),
  [`vignette("agents")`](https://ijapesigan.github.io/rProject/articles/agents.md),
  and
  [`vignette("rProject")`](https://ijapesigan.github.io/rProject/articles/rProject.md):
  which types keep an Overleaf mirror, the r-hub setting, `gh` and
  `glab` on a machine, and links to the new vignettes.
- The global instructions: a restyle by `make lint` is always sent;
  which types keep an Overleaf mirror; the mirrors live in one group; a
  pull request on a public repository is ported, never merged.

## rProject 0.0.149

### Fixed

- ShellCheck (the public “Shell Check” run of 0.0.148): `rp-mirror.sh`
  names the variables that `rp-common.sh` sets (SC1091, SC2154);
  `rp-pack.sh` no longer reads the exit code of `grep -q` at the end of
  a pipe under `pipefail`.

## rProject 0.0.148

### Fixed (found by the rollout trials)

- `verify.sh` takes as template output only the files the project’s type
  gets (the sets of the manifest): `.setup/readme/README.Rmd` of a
  package is the project’s own file again, and is compared and copied.
- `verify.sh` restores a file that a send made elsewhere added and the
  folder never had (`(<n> restored)`), and merges the rows of the pushed
  `.setup/logs/index.md` into the local one (`(<n> rows of index.md)`);
  a local row is never lost, and a file changed on both sides stays and
  is named.
- [`Log()`](https://ijapesigan.github.io/rProject/reference/Log.md)
  lists a file under “Delete” only when the last push recorded in the
  project’s `index.md` had it; a file that is only in the private
  repository goes under “Only in the private repository (not sent; it
  keeps them)”.
- [`Log()`](https://ijapesigan.github.io/rProject/reference/Log.md) does
  not list `.setup/notes/notes` where the private repository does not
  track it.
- [`Style()`](https://ijapesigan.github.io/rProject/reference/Style.md)
  (and so `make lint`) leaves the locked copies of another library as
  they are.

## rProject 0.0.147

### Mirror

- A project may have a mirror: a second private repository that only
  receives (`.setup/repo/private-mirror.md`: its address, or `none`).
  `send.sh` pushes the sent commit there after a passing verify; a
  failed mirror push does not fail the send.
- `rp mirror` pushes the head of the private repository to the mirror,
  or says that it is up to date; `rp mirror --check` only says whether
  it is behind.
- rProject’s own mirror is on Penn State’s GitLab.

### Fixed

- `verify.sh` runs under the bash of macOS (3.2) again: no associative
  array.
- Tests: on Windows, the executable bit of the simulation scripts is not
  checked, and the test of the ignored build files is skipped.

## rProject 0.0.146

### Records

- `rp pack` packs the change-set logs and the closed specs (`done`,
  `dropped`, `shelved`) dated more than 14 days ago into one archive a
  month, `.setup/logs/archive/YYYY-MM.tar.gz` and
  `.setup/ai/specs/archive/YYYY-MM.tar.gz`, each folder with a sorted
  `index.tsv` (file, month, sha256, bytes; a spec’s status), so that the
  private repository stays small enough for Overleaf’s GitHub sync
  (rProject’s mirror could not pull at 1,555 files and 6.6 MB of text).
  Only files that are sent and the same as `.verify` are packed;
  `index.md`, an open or waiting spec, and a log with a pending push or
  a `TODO` stay plain files. The same files give the same bytes; a file
  that is in an archive with other content is never replaced (the
  command stops and names it). `--dry-run`, `--days N`.
- `rp unpack <file>` prints a packed log or spec.
- `rp wrap` runs `rp pack` before its send and refreshes the log’s file
  list (`make log UPDATE=TRUE`) when files were packed; not for
  `--fixup`; `RP_PACK=0` skips it.
- rProject’s own records: 120 logs and 143 specs are packed.

## rProject 0.0.145

### Changed

- [`Log()`](https://ijapesigan.github.io/rProject/reference/Log.md) and
  [`Verify()`](https://ijapesigan.github.io/rProject/reference/Verify.md)
  compare `.setup/notes/claude.txt` only where the private repository
  already tracks it: it is never a “New” file of a log (before, only
  type `infra` left it out). `rp wrap` says “claude.txt stays local”
  there.
- `rp test` runs at most `RP_TEST_JOBS` cases at once (default 8): all
  at once, git now and then could not fork on a submit node.

### Fixed

- [`Send()`](https://ijapesigan.github.io/rProject/reference/Send.md)’s
  “overwrites:” lines also name a push of the user’s that is older than
  the session’s first pull, when the copy being sent is an older version
  of the file (`.SendOverwrittenBase()` looks the copy up in the file’s
  last 200 commits); a stale copy is now reported even when the session
  has no recorded base.
- [`Conform()`](https://ijapesigan.github.io/rProject/reference/Conform.md)
  (rule `repo`) accepts `none` in `.setup/repo/private-overleaf.md` (no
  Overleaf mirror), as
  [`Verify()`](https://ijapesigan.github.io/rProject/reference/Verify.md)
  does; both read it with `.RepoOverleafNone()`.

## rProject 0.0.144

### Added

- The archive of a simulation (spec `2026-12-25-sim-archive.md`): cells
  are written to a fast tier and each finished block is packed into one
  file. `SIM_OUTPUT` stays the fast tier; `SIM_ARCHIVE` is new (on Roar
  `/scratch/$USER/archive/sim`, a staging place: nothing is uploaded).
  Three scripts are written once into `.sim/` of a simulation (a `man`
  project with `.sim/README.md`; a `man` project without it gets none)
  by `make project` (`.TemplateOnce()`, from `inst/template/once/`), and
  [`Conform()`](https://ijapesigan.github.io/rProject/reference/Conform.md)
  flags a copy that differs (rule `sim-move`, class `decide`; the values
  of `#SBATCH --mem` and `--time` of the job are the project’s own):
  - `sim-move.sh [<output> <archive>]`, the mover (plain bash, no
    image). For each block folder `block-*` with the file `DONE` and no
    marker it writes the SHA-256 of each cell into `block-<n>.sha256`
    (before any compression), packs the cells as `block-<n>.tar.gz` on
    the node’s local disk, copies both to `.incoming/` of
    `<SIM_ARCHIVE>/<project>/<study>/`, unpacks the copy and checks
    every cell against the list, renames the `.tar.gz` and then the list
    into place, and only then deletes the block’s folder. One run at a
    time (`flock`); a failure leaves the block, and the next run tries
    again; an archived block is never written again. It stops when
    `SIM_OUTPUT` or `SIM_ARCHIVE` is not set, when they are the same
    folder, or when one is inside the other. It prints one line and
    writes `<work>/tmp/YYYY-MM-DD-sim-move-<project>.log`.
  - `sim-move-job.sh`, its Slurm job: one CPU, after the array only
    (`SIM_ARCHIVE=<folder> sbatch --dependency=afterany:<array job> sim-move-job.sh`,
    from `.sim/`); no account in the file.
  - `sim-split.sh split <file or folder>` cuts each `.tar.gz` over the
    limit of an upload (`SIM_SPLIT_BYTES`, default 2,000,000,000: a
    release asset stops at 2 GB) into `<name>.part-000`, … and writes
    `<name>.parts.sha256` (each part, and the whole file);
    `sim-split.sh join <name>.parts.sha256` checks each part, joins
    them, and checks the whole file. Neither deletes a file.
- The simulation style guide (`rProject-008-style-simulation.Rtex`,
  `simulation.md`) has a section “Tiers and the archive”: the two
  settings, `DONE`, the mover, resume against the checksum lists (never
  the `.tar.gz` files), the file counts, the split, and “a study that is
  not for a paper keeps its summaries only”. The AGENTS.md section of a
  simulation says where output lives, and that an agent never deletes a
  block or an archived file and never runs the mover on real output.
- `rp test` runs the mover, its job, and the split on throwaway blocks
  (`test_sim_move`, `test_sim_move_job`, `test_sim_split`).

### Changed

- The “Make targets” table of a project’s `AGENTS.md` lists only the
  targets the project’s `Makefile` has
  ([`AI()`](https://ijapesigan.github.io/rProject/reference/AI.md),
  `.AITargets()`): a row of `inst/ai/agents.md` stays when its target
  (the first word after `make` in its first cell) is a target of the
  project’s own `Makefile`; when the project has none, of its type’s
  template `Makefile`; when neither exists, every row stays. A `docker`,
  `infra`, `cv`, `grant`, `organize`, or `lib` project no longer gets
  the rows of `make test`, `make word`, `make wordpull`, and
  `make linked`; a `review` project also loses `make lint`,
  `make sizecheck`, `make spec`, `make log`, `make sharepull`,
  `make dotfiles`, and `make conform`. The rows a manuscript adds
  (`make latex`, `make pdf`, `make latexclean`) are filtered the same
  way.

- The `make all` row says what the type’s `all` runs when that is not
  the full build: `docker` “project, lint, build, docs”; `infra`
  “project, pkg, lint”; `cv` and `grant` “project, pkg, tinytex, lint,
  bib, latex”; `organize` the same and “organize”; `review` “project,
  review, reviewindex”. The types whose `all` is the full build keep
  “build, docs, LaTeX, pkgdown, quarto, coverage”, so their `AGENTS.md`
  does not change. Each project gets the new table at its next
  `make project`. `.AITargetsRules()` reads the rules of a `Makefile`.

- `.TemplateOnce()` takes the project’s type (`type`, default `NULL`;
  the three scripts need type `man` and `.sim/README.md`), and every
  `.sh` file it writes into `.sim/` is executable.

- The block of the commit message that `make log` and `make fixup` write
  opens with a named fence (```` ```text ````): the house lint
  `md-fence` warned on line 7 of every log. The readers
  (`.SendMessage()`, `.SendSubject()`, `.VerifyLogScope()`,
  `.ConformLogFill()`) take a bare fence and a named one, so the logs
  already written stay as they are; no script in `.setup/scripts/` reads
  the block.

- A file that
  [`AI()`](https://ijapesigan.github.io/rProject/reference/AI.md) writes
  (`AGENTS.md`, `CLAUDE.md`, `.github/copilot-instructions.md`) is
  listed under “Edited”, and sent, when the private repository has it
  and it differs from the project’s (`.VerifyAI()`): the repository and
  its Overleaf mirror no longer keep a stale copy (the `CLAUDE.md` of
  `home-cluster`). One that the repository does not have stays
  “generated, not sent”, and a missing local one is not a deletion. The
  other generated files (`NAMESPACE`, `man/`, `README.md`, …) are
  skipped as before. `make verify` names such a file under “Unlisted
  changes” until it is sent.

### Fixed

- `make log` no longer lists, as new, the build files of a LaTeX
  document of the project’s own (`doc/` of `home-cluster`: `.aux`,
  `.fdb_latexmk`, `.fls`, `.log`, `.out`, `.toc`), and `make verify` no
  longer names them under “Unlisted changes” (`.VerifyChanges()`,
  `.VerifyByproducts()`, `.VerifyIgnored()`). The rule is narrow on
  purpose: a file that is not in the private repository, has the
  extension of a LaTeX by-product, lies next to the source of the same
  name (`.tex`, `.Rtex`, `.ltx`), and is ignored by the project’s root
  `.gitignore`. “Ignored” alone is not the rule: the `.gitignore` shapes
  the public export, and the private folders and the results a project
  holds back from the public repository are ignored and sent.
- `make log` does not list `.setup/notes/claude.txt` in an `infra`
  project, which never commits it. The other types send it at “wrap”, as
  before.
- `verify.sh` copies a file that an earlier pull left behind. The copy
  step looked only at the commits the pull itself brought in
  (`before..after` of `.verify`), so a push of the user that `.verify`
  already had (pulled by a `verify.sh` older than the copy step, as in
  `docker-005-ssm` and `docker-r2u` after their upgrade from 0.0.115, or
  by a pull the project did not run) was never copied: no “O2G:” line,
  `make log` listed the file as “Edited”, and a send would have removed
  the user’s change. Now, pull or no pull, every pushed file is compared
  with the project’s (one `git hash-object` process), and a file that
  differs and whose copy here is an earlier version of the pushed file
  (a blob among its last 200 commits) is behind, not changed here: it is
  copied, logged (`behind <file> (<commit>)` in
  `<work>/tmp/YYYY-MM-DD-verify.log`), its newest commit gets its row in
  `index.md` when it is not a send, and the line says so
  (`O2G: 0 commits, 1 file (1 behind an earlier push)`). Never by this
  rule: a file whose copy matches no earlier version (changed here, as
  before), a file deleted here, a file
  [`Verify()`](https://ijapesigan.github.io/rProject/reference/Verify.md)
  skips (the list of `.VerifyChanges()`: generated, local only, secret;
  the library copies in `R/`, the knitted vignettes, the files of the
  data manifest), a file make writes (`.setup/scripts/` but `project.R`,
  `.github/`, the tier 2 files of rProject’s manifest where it is
  found), and a file that the log of a pending push names (a version
  restored on purpose: it is named in the “not copied, changed here too”
  line). `rp test`: `test_verify_behind`, `test_verify_behind_changed`,
  `test_verify_behind_skipped`.
- `build-docs.sh` replaces an image in one step: the new image is copied
  next to the old one under another name and then renamed. The staging
  folder is on another file system, where the move was a copy, and a job
  that started meanwhile could read half an image.

## rProject 0.0.143

### Added

- `rp audit` (in rProject:
  `bash .verify/.setup/scripts/rp audit [<project> | all] [--write]`;
  keyword “audit ”): is the private repository enough to continue a
  project? Each file of the folder is compared, byte by byte, with the
  pushed state as pulled (`.verify`), and is one of: the same;
  different; rebuilt by make (`.library`, `detritus/`, the sites, the
  clones, `man/`, the PDFs and figures, the template’s files, the copies
  of library files, the images of `.sif/`); listed; or only here. A
  project passes when `.verify` is the pushed state, nothing differs,
  and nothing is only here. It prints one line; the tables are
  `<work>/tmp/YYYY-MM-DD-audit.tsv` and `.detail.tsv`
  (`audit.<project>.*` for one project). Read-only, and nothing is
  pulled; `REMOTE=1` also asks the repository for its newest commit. A
  file with `secrets` in its path, a `.Renviron`, and a `.Rhistory` are
  named and never opened. The global instructions say that a project’s
  folder is removed from a machine only after `rp audit <project>` says
  “pass”.
- `.setup/repo/local-only.tsv` (new, tracked, per project): what is only
  on the machine on purpose (`path`, `kind`, `where`: the place of the
  real copy, or `none`). A folder’s row covers what is in it, and the
  rows of the data manifest (`.setup/repo/data.tsv`) count too.
  `rp audit <project> --write` adds a row with `TODO` for each folder or
  file that is only here; a row counts once its `TODO` is replaced, and
  the file goes out with the project’s next send.

### Changed

- `make lint` stops on every `lintr` finding, not only on a line over 80
  characters, in the projects whose public CI lints (types `cran`,
  `rProject`, `man`, and `talk`): the CI job (“Lint R Package”,
  `LINTR_ERROR_ON_LINT: true`) fails on any finding, and until now such
  a finding passed `make lint`, `make all`, and `make auto` and failed
  on GitHub after the release. `.LintGate()` prints one summary line and
  the findings grouped by file (the first 20, then “… and more”).
  Findings in locked copies of another library
  (`.setup/r-dependencies/<lib>/` and their copies in `R/`) do not stop:
  they are counted in one line and fixed in the parent library. A
  justified `# nolint: <linter>. Reason: <why>.` and
  `LINTR_ERROR_ON_LINT=false` work as before. `make verify` still checks
  line length only.
- Type `docker` takes the `common` set like every other pushed type
  (`.TemplateSets()`: `docker = c("common", "docker")`), so a shared
  script is one file, not two: the six copies in
  `inst/template/docker/dot-setup/scripts/` (`.gitignore`, `clone.sh`,
  `make-install.R`, `make-packages.R`, `make-project.R`, `send.sh`) are
  deleted. `.TemplateSkip()` leaves out, for `docker`, `.setup/latex/`,
  `.setup/load/`, `.setup/r-miscellaneous/`, and the file
  `.setup/scripts/image-lock.sh` (an image has no lock); an entry of
  `.TemplateSkip()` is now a folder or the full path of one file. A
  `docker-*` project gains five files (`.github/.gitignore`,
  `agents.sh`, `clone-private.sh`, `clone-overleaf.sh`, `share.sh`) and
  loses none: `make agents` and `share.sh` now find their scripts.
- The `Makefile` of type `docker` has only what an image uses: the
  targets `pkgdown`, `quarto`, `latex`, `pdf`, `latexclean`, `coverage`,
  `vignettes`, `tikz`, `bib`, `bibrproject`, `tinytex`, `tinytexforce`,
  `cleantinytex`, `data`, `dependencies`, `manifest`, and `install` are
  gone. `make push` (the Make Project workflow) is `build`, `docs`, and
  `cleanpush`; `make all` is `project`, `lint`, `build`, and `docs`;
  `build` is `project`, `pkg`, and `lint`; `docs` is `readme`.
  `make project` and `make upgrade` take a missing `make-project.R` from
  the `common` set. `.library/` is a standard folder for `docker`
  (`make tree`).
- `build-rproject.sh` and `pub.sh` clean up after themselves, as
  `build-docs.sh` does. The clones are throwaway: a run that ends well
  removes its folder in `<work>/tmp` and leaves its logs and status
  file; a run that stops keeps the folder, writes an `OWNER` file in it,
  and names it in its one line and in the status file
  (`folder kept: <folder>`); an empty folder is removed. In a Slurm job
  that runs `make.sh` itself (`BUILD=host`), the folder is on the node’s
  local disk (`${TMPDIR:-/tmp}/$USER-<job>`). The removal checks the
  folder’s name first. `build-docs.sh` names its folder the same way
  when it stops.
- `build-docs.sh`, `build-rproject.sh`, and `pub.sh` stop, before they
  clone or unpack, when the scratch folder has fewer than 100,000 files
  free: `free_files_check` in `rp-common.sh` reads
  `check_storage_quotas` as the quota line of `rp start` does
  (`RP_FREE_FILES` and `RP_FILE_LIMIT` change the numbers), and is
  silent where that command does not exist.
- The agents `pub-check`, `rollout`, and `verify` put their clones and
  scratch files in the session’s scratchpad or on the node’s local disk,
  never in `<work>/tmp`, and remove them before they return
  (`make aiglobal` on each machine).
- The global instructions name the folder of a new pin as `rp sif-pin`
  chooses it since 0.0.131 (`/scratch/ibp5092/sif` on Roar, else
  `~/work/sif`).

### Fixed

- `build-docs.sh` no longer leaves a new `docs.sif` staged for a job
  that does not use it. The “in use” check looked for the text
  `docs.sif` in each queued job’s script, and every `.sim/make.sh` has
  it in a comment and in its fallback line, so the job of a project on
  its own pinned image counted (2026-12-24). A comment no longer counts,
  the name must match as a whole, and a `.sim/make.sh` whose project has
  `.sif/pull.sh` or `.sif/build.sh` counts only when that script names
  the image.
- `rp test`: `test_wrap_clone` no longer depends on file times. Its hard
  link changed the file’s ctime, and a second that passed between the
  clone and the link made the next pull rewrite the file.

## rProject 0.0.142

### Changed

- Type `infra` gets the shared layer only: `.TemplateSkip()` names the
  folders of the `common` set that a type leaves out, and `infra` leaves
  out `.setup/latex/` (the preamble and the knitr scripts),
  `.setup/load/`, and `.setup/r-miscellaneous/` (`texHelper`).
  [`Template()`](https://ijapesigan.github.io/rProject/reference/Template.md)
  writes 22 files in `home-cluster` where it wrote 68. The folders
  `detritus/`, `.setup/latex/`, `.setup/latex/clean/`, `.setup/load/`,
  and `.setup/r-miscellaneous/` are no longer standard for `infra`, and
  its `make all` is `project`, `pkg`, and `lint` (no `tinytex`, `bib`,
  or `latex`). The other types are unchanged.

## rProject 0.0.141

### Changed

- `send.sh` stops, before anything else, when the topic’s log still has
  a placeholder of `make log` (a line that ends with `TODO`): nothing is
  sent. Until now only `rp wrap` checked this, and a direct `send.sh`
  could push a commit whose message was the placeholder.
- `rp wrap` lists, before “ready”, the project’s folders in `<work>/tmp`
  (those whose `OWNER` file names the project), with their file counts:
  a folder the handoff names (`tmp/<name>`) is kept, the others are the
  session’s to remove. Nothing is removed by `rp wrap`.

## rProject 0.0.140

### Added

- `rp data` (in rProject:
  `bash .verify/.setup/scripts/rp data put|get|status <project>`): a
  project’s large files as release assets of a private data repository,
  `jeksterslab-psu/<project>-data` (`.setup/repo/private-data.md`), with
  a tracked manifest, `.setup/repo/data.tsv` (path, release, asset,
  bytes, SHA-256, date). `put` uploads the files as one dated release,
  creates the repository when it is missing, and writes the rows; an
  unchanged file is not uploaded again. It refuses a file of 2 GB or
  more, restricted data (`.setup/data-private/`), a file the private
  repository tracks, and a path outside the project. `get` downloads
  what is missing and checks each SHA-256; `status` lists the rows and
  the files over 50 MB that are in no repository. `--dry-run` says what
  would be done. `make` never uploads or downloads.
- `make log`, `make fixup`, and `make verify` leave the files of the
  manifest out: they are not listed, sent, or compared.

## rProject 0.0.139

### Changed

- One `make latex` is enough for a response letter, also after
  `make clean`. A letter (a document that loads `rproject-revision` with
  the option `letter`) gets its page numbers while it is knitted, from
  the manuscript’s last compilation;
  [`LatexMake()`](https://ijapesigan.github.io/rProject/reference/LatexMake.md)
  now knits and compiles each letter once more when its pages differ
  from the new ones. A `\pg` or `\pp` key that still has no page (no
  `\revlabel` with that name) gives a warning that names it in
  `make latex`, and stops `make latexclean`.
- `make latexclean` without `FILE=` also writes the response letters,
  after the other documents and without a tracked PDF. It names the
  documents it leaves out (“skipped (no tracked changes)”) and each
  folder or zip in `.setup/latex/clean/` that the run did not write and
  that is older than its source (“stale”); nothing is deleted, and the
  `-incoming` and `-word` folders are not looked at.
- New lint rule `tex-revision` (a warning): a citation command or a
  `\footnote` in `\deleted{}` or in the old side of `\replaced{}{}`,
  with the file and line. When a tracked PDF does not compile,
  [`LatexClean()`](https://ijapesigan.github.io/rProject/reference/LatexClean.md)
  adds these lines to its message, since LaTeX’s own error points
  elsewhere.
- [`LatexKnit()`](https://ijapesigan.github.io/rProject/reference/LatexKnit.md)
  and
  [`LatexCompile()`](https://ijapesigan.github.io/rProject/reference/LatexCompile.md)
  have the argument `file` (one document).

### Fixed

- [`LatexKnit()`](https://ijapesigan.github.io/rProject/reference/LatexKnit.md)
  did not replace the copy of a plain `.tex` document in `detritus/tex/`
  when the source changed.

## rProject 0.0.138

### Changed

- `.sim/make.sh` (the template; a project gets it by replacing its copy)
  first says in plain words what the job does: a block “This job:” with
  what is rebuilt (`CLEAN`), whether the saved results and fits are kept
  or removed (`CLEAN_DATA`), whether the public repository is touched
  (`PUSH`), and whether rProject is upgraded. `CLEAN=1` is a clean build
  and keeps the saved results; only `CLEAN=1 CLEAN_DATA=1` fits the
  models again. The usage lines say the same, and `keywords.md` has the
  entry “clean build” and “clean results”; on “clean” alone, the agent
  asks.
- With `CLEAN_DATA=1`, the job lists the files it removes in `tmp/` next
  to the project (`<date>-<project>-clean-data-<job>.txt`) and, at its
  end, names those that no script wrote again.
- The lines `#SBATCH --mem` and `#SBATCH --time` of `.sim/make.sh` are
  the project’s own. `make conform` (rule `sim-make`) no longer compares
  their values, and `release-run.sh` and `pub.sh` pass `--mem` and
  `--time` only when `MEM` or `TIME` is given, so a project that needs
  16G keeps it in the keyword builds too.
- A build no longer changes its tools without a request. A project
  without a lock used to follow the newest rProject on GitHub at every
  `make project` (so also in `make all` and `PUSH=0` jobs); it now keeps
  the rProject in its `.library` and says when a newer one exists. The
  newest is installed when `.library` has none, with `make upgrade`, or
  with `LOCK=FALSE`. A publish still upgrades: `.sim/make.sh` without
  `PUSH=0` runs `make upgrade` before `make release`.
- `make project` and `make upgrade` print one line,
  `rProject <old> -> <new> (<commit>)` or
  `rProject <version> (unchanged)`, and `.sim/make.sh` repeats it at the
  end of the job.

### Fixed

- `make upgrade` did not last in a project with a lock: the next
  `make project` (which `make auto` runs) read the old lock and
  installed the old rProject again, and
  [`Lock()`](https://ijapesigan.github.io/rProject/reference/Lock.md)
  recorded it. `make upgrade` now writes the new commit and version to
  the lock.
- `rp tmp-clean` stopped with “slurm.sh: No such file or directory”:
  `rp` runs its scripts from a temporary copy, which lacked `slurm.sh`.

## rProject 0.0.137

### Added

- A folder named `not-run/`, at any depth in `.setup/data-analysis/` or
  `.setup/data-process/`, is left alone:
  [`DataAnalysis()`](https://ijapesigan.github.io/rProject/reference/DataAnalysis.md)
  and
  [`DataProcess()`](https://ijapesigan.github.io/rProject/reference/DataProcess.md)
  do not source its scripts and say how many they left out, and
  `clean = TRUE` and `CLEAN_DATA=1` do not remove its files. Keep there
  a script that belongs to the project but is not part of the build
  (until now such scripts had to move to `.setup/notes/`). The folder
  has no effect on what is public: a script there is public unless the
  project’s `.gitignore` lists it.
- `make conform` has the rule `results-folder` (class `decide`): a file
  of `.setup/data-analysis/` or `.setup/data-process/` that is not a
  script (`.R`, `.Rmd`, `.md`, `.sh`) and is outside `results/` is a
  file to move. `not-run/` and a `.gitignore` are not flagged.

### Changed

- `clean = TRUE`
  ([`DataAnalysis()`](https://ijapesigan.github.io/rProject/reference/DataAnalysis.md),
  [`DataProcess()`](https://ijapesigan.github.io/rProject/reference/DataProcess.md))
  and `CLEAN_DATA=1` (`.sim/make.sh`) now remove everything in a
  `results/` folder of the two stage folders, whatever the extension,
  and every `*.Rds` outside it as before. A `.gitignore` stays, so an
  empty `results/` remains in git. A `.sim/make.sh` that exists is the
  project’s: it gets the new rule when the project takes the template’s
  version.

## rProject 0.0.136

### Fixed

- `make log` and `make fixup` listed under “Delete” every file that the
  private repository has and the working copy lacks, and the send then
  deleted it. After `CLEAN_DATA=1`, results that no script wrote again
  were deleted from the private repository this way
  (manEmotionMultipleTimescales, 26 files). The private repository is
  the reference, and a pushed result saves a long run: results and data
  that are missing here are now listed under “Missing here (not sent;
  the private repository keeps them)” and stay. To delete one, move its
  line under “Delete”; `make log UPDATE=TRUE` keeps it there. This
  covers `data/`, `.setup/data-raw/`, `.setup/data-private/`,
  `.setup/data-dependencies/`, `.setup/latex/figures/`, everything in
  `results/` of `.setup/data-analysis/` and `.setup/data-process/`, and,
  until a project moves its generated files into `results/`, every file
  of those two folders that is not a script (`.R`, `.Rmd`, `.md`,
  `.sh`).
- The lists no longer name the output of the Slurm jobs (`.sim/*.out`,
  `.sim/*.err`), which also caused the “Unlisted changes” warning of
  every verify.
- In manuscripts and talks, the lists now include
  `.setup/latex/figures/`: a new or redrawn figure is sent, since
  Overleaf cannot draw it. A PDF that differs only in its creation date,
  modification date, or ID is not a change.

### Changed

- Generated files of the analysis and process scripts belong in a
  `results/` folder of the stage (`.setup/data-analysis/results/`,
  `.setup/data-process/results/`); everything outside it is a source.
- `make log` and `make fixup` stop on a listed file over the Overleaf
  limits (50 MB, or 2 MB for a text file) and name it: shrink it, or
  keep it out of the project.
- [`Send()`](https://ijapesigan.github.io/rProject/reference/Send.md)
  prints the name of every file it deletes.
- The first `make log` of a manuscript or talk after this release may
  list figures that changed long ago.

## rProject 0.0.135

### Fixed

- The public CI of a project failed when a public script in
  `.setup/data-analysis/` or `.setup/data-process/` sourced a script
  that the project’s `.gitignore` held back
  ([`DataAnalysis()`](https://ijapesigan.github.io/rProject/reference/DataAnalysis.md)
  sources every public script).
  [`Public()`](https://ijapesigan.github.io/rProject/reference/Public.md)
  now stops the publish and names both files; a name in a comment does
  not count.
- A CI install could fail with “Bad GitHub credentials (HTTP 401)” on a
  public package when the `PAT` secret had expired or was being
  replaced. The install and build steps of the workflows now use the
  token GitHub gives each run (`github.token`). `secrets.PAT` stays
  where CI pushes, since a push with the run’s own token starts no
  workflow, and for the container registry login.
- The smoke test that
  [`Template()`](https://ijapesigan.github.io/rProject/reference/Template.md)
  writes once had a line over 80 characters for a long package name,
  which fails the public lint. The template now has one argument per
  line. A smoke test that exists is the project’s and is not rewritten:
  wrap its line by hand.
- The public “Lint R Package” run of 0.0.134 failed on a `seq_linter`
  finding in
  [`Public()`](https://ijapesigan.github.io/rProject/reference/Public.md).

### Changed

- `make lint` now stops on a line over 80 characters in manuscripts and
  talks too (types `man` and `talk`), as their public CI does.
  `LINTR_ERROR_ON_LINT=false` switches it off.
- A project that installs a private GitHub package in CI would need
  `secrets.PAT` back in its workflow; none does (21 repositories
  checked, 2026-12-24).

## rProject 0.0.134

### Fixed

- `make auto` kept a file public after the project ignored it: git
  applies `.gitignore` to untracked files only, and the publish commits
  the index of the public clone.
  [`Public()`](https://ijapesigan.github.io/rProject/reference/Public.md)
  now takes every tracked file that the project’s own `.gitignore` files
  ignore out of that index and names each one (the working file stays;
  the older public commits still hold it). A global ignore file of the
  machine does not count. Such files also escaped the private-folder, 50
  MB, and token checks, and the file count of the check was lower than
  the public tree (found in manEmotionMultipleTimescales: three analysis
  scripts).
- [`Dependencies()`](https://ijapesigan.github.io/rProject/reference/Dependencies.md)
  deleted `.setup/r-dependencies/libs.txt` in a public copy, which has
  no `<lib>` folders, and the house check `file-name` then failed on the
  locked copies in `R/` (processLM’s CI, 2026-12-13). `libs.txt` now
  stays while `R/` holds a copy of a library it names.

### Changed

- The first publish of a project after this release removes what its
  `.gitignore` already meant to hold back: the copies in
  `.setup/r-dependencies/<lib>/` (ten `cran-*` packages), `.sim/make.sh`
  where it was tracked, a tarball in manMetaVAR.

## rProject 0.0.133

### Fixed

- [`LatexClean()`](https://ijapesigan.github.io/rProject/reference/LatexClean.md)
  wrote `.setup/latex/clean/.gitignore` with `!.gitignore`, so that file
  was in the public export of a private folder, and `make auto` refused
  to publish any project that had run `make latexclean` (found in
  manEmotionMultipleTimescales). The file is now `*` and `*/` only; the
  next `make latexclean` rewrites it.

## rProject 0.0.132

### Changed

- The Slurm account is a variable. No script gives `sbatch` an account:
  `sbatch` reads `SBATCH_ACCOUNT`, and `.setup/scripts/slurm.sh` (new,
  sourced) is the one place that names the default, `open`.
  `SBATCH_ACCOUNT=<account>` in front of `build-docs.sh`,
  `build-rproject.sh`, `pub.sh`, `release-run.sh`, or
  `rp tmp-clean pack` changes it for one run, and the keywords take “on
  ” (“build rProject on ”). Each script logs its account.
- `slurm_wait` (in `slurm.sh`) replaces `sbatch --wait` in
  `release-run.sh` and in the image step of `build-docs.sh`: a job
  counts only when Slurm reports `COMPLETED` (a job cancelled in the
  queue made “build docs” say `done` without an image), and a job that
  waits 10 minutes for a limit of the account (`AssocGrpBillingMinutes`:
  no minutes left) is cancelled and stops the run with the account’s
  name. `release-run.sh` prints `failed slurm` for such a job.
- `.sim/make.sh` (the template): the usage line no longer names an
  account.

### Added

- `make lint`, rule `sh-account` (`.LintShScript`): a script that names
  a Slurm account (`--account`, `sbatch -A`, `#SBATCH -A`).
- Style guides 007 (shell) and 008 (simulation): no account in a script.

## rProject 0.0.131

### Changed

- Which projects pin their image: every manuscript (`man`) and talk
  (`talk`) has `.sif/pull.sh`, pinned to its own image or to a digest of
  `ijapesigan/docs`, and keeps that image until the pin is moved. The
  other types have no `pull.sh` and use the current
  `~/work/sif/docs.sif`. rProject’s own `.sif/pull.sh` (0.0.130, a
  trial) is removed.
- `release-run.sh` (and so “pub ”, “build docs”, and “build rProject”)
  no longer passes its image to a project that pins one (`.sif/pull.sh`
  with a digest, and a `.sim/make.sh` that reads it): the project is
  built with its pinned image, by hand or by keyword.
- `rp sif-pin`: a new pin goes to `/scratch/<user>/sif` where
  `/scratch/<user>` exists (a pinned image can be pulled again after a
  purge), else to `~/work/sif`; an existing pin keeps its folder.

### Added

- [`Conform()`](https://ijapesigan.github.io/rProject/reference/Conform.md),
  rule `sif-pin` (`decide`): a manuscript or a talk without a pinned
  `.sif/pull.sh` (or a `.sif/build.sh`), and a `pull.sh` in a project of
  another type.
- `rp start` says when a manuscript or a talk has no pin.

## rProject 0.0.130

### Fixed

- ShellCheck in CI (the Shell Check failure of 0.0.129):
  `rp-tmp-clean.sh` no longer pipes into `grep -q` under `pipefail`
  (SC2337).
- `rp sif-pin` with no argument (the image files that no `pull.sh`
  names) reads the scratch folder from `RP_SCRATCH`, as `rp start` does,
  so `rp test` stays in its own folders.

### Changed

- rProject’s own image is declared by `.sif/pull.sh` (pinned to a digest
  of `ijapesigan/docs`), and its `.sim/make.sh` is the 0.0.129 script.

## rProject 0.0.129

### Changed

- `.sim/make.sh` (`inst/template/once/sim-make.sh`) uses the image the
  project declares. With `.sif/pull.sh`, which pins a published image by
  digest, never by a tag
  (`docker://<namespace>/<name>@sha256:<digest>`), the image file is
  named by the digest,
  `~/work/sif/<name>-<the first 12 characters of the digest>.sif`, so
  each pin has its own file and one project’s pin never replaces the
  image of another. `pull.sh` names the folder (`bash pull.sh --file`
  prints the file): `~/work/sif`, or a folder given to `rp sif-pin`,
  such as `/scratch/<user>/sif`, since a pinned image can be pulled
  again after a purge. When that file is missing, `pull.sh` makes it: a
  hard link when `~/work/sif/<name>.sif` already is the pinned image
  (its label `org.opencontainers.image.base.digest`), else a pull, with
  the temporary files on the node’s local disk. A `pull.sh` without a
  digest, or a failed pull, stops the job. No registry is asked. With no
  script in `.sif/`, the image is `~/work/sif/docs.sif`, and the job
  says so. `SIF=<path>` still wins. The guessed images
  (`~/work/sif/<project in lower case>.sif`, and the name read from an
  unpinned `pull.sh`) are no longer used. A project takes the new script
  by replacing its copy (`make conform`, rule `sim-make`).
- Global instructions: a project with a manuscript keeps its own private
  Overleaf project as a mirror; the co-authors edit only the share
  project. `none` in `.setup/repo/private-overleaf.md` is only for a
  project with no Overleaf project.

### Added

- `rp sif-pin <project> <namespace>/<name>@sha256:<digest> [<folder>]`
  (`.setup/scripts/rp-sif-pin.sh`): writes the project’s `.sif/pull.sh`
  from `inst/template/once/sif-pull.sh` (new) with the digest it is
  given; a tag is refused, and no registry is asked. It is the only step
  that moves a pin, and it does not pull. Without an image it writes
  `pull.sh` again with the pin it holds; without a project it lists the
  image files in `~/work/sif/` that no `pull.sh` names. `pull.sh` links
  `.sif/<name>.sif` to the image file. Keyword “build sif ”:
  `rp sif-pin` with the published digest, then the pull.
- `inst/template/once/sif-build.sh`, for an image that cannot be
  published (proprietary software): `.sif/build.sh` builds
  `~/work/sif/<name>.sif` from `.sif/<name>.def` and records the
  definition’s SHA-256 in `~/work/sif/<name>.sif.def.sha256`.
  `.sim/make.sh` runs it when the image file is missing or the
  definition changed; a failed build stops the job, and so do `pull.sh`
  and `build.sh` together.

## rProject 0.0.128

### Fixed

- `test-rProject-send-overwritten-dot.R` on Windows
  (R-CMD-check-standard and -full of 0.0.127): its git commands set
  `core.autocrlf=false`, so the committed file and the project’s file
  have the same line ends.

## rProject 0.0.127

### Fixed

- The public CI of 0.0.126. The tests of the `grant` and `review` types
  (0.0.119, 0.0.118; first in CI with 0.0.126) call
  [`Template()`](https://ijapesigan.github.io/rProject/reference/Template.md),
  which writes nothing in GitHub Actions: they now set `GITHUB_ACTIONS`
  to `false`, as `test-rProject-template.R` does. ShellCheck (a newer
  version in CI): `verify.sh` (every type) and `spec-status.sh` no
  longer pipe into `grep -q` and `grep -m` under `pipefail` (SC2337),
  and `rp-test.sh` uses `cp -R` (SC2336).

## rProject 0.0.126

### Added

- Type `infra` (sets `common` and `infra`), for machines, dotfiles, and
  tools without an R package; guessed from the prefix `home-`. It has
  the shared layer only (`project.R`, `.setup/repo/`, `ai`, `logs`,
  `todo`, `notes`, the `Makefile`, `send.sh`, and verify), no public
  repository (`make auto`, `make release`, and `make clone` refuse), and
  its own optional folders `machines/` and `doc/` (the design document,
  plain `.tex`: `.gitignore` leaves out only its build files).
  `inst/ai/section-infra.md` holds its privacy rule: secrets never enter
  the project.

## rProject 0.0.125

### Removed

- The upload workflow, unused since 0.0.97 (`send.sh` pushes to the
  private repository): `Upload()`, `make upload` (every Makefile), the
  upload folders, and with them the “Upload folder” check of
  [`Verify()`](https://ijapesigan.github.io/rProject/reference/Verify.md),
  the `upload-tier2` and `upload-drift` rows of
  [`Conform()`](https://ijapesigan.github.io/rProject/reference/Conform.md),
  and the argument `dest` and the value `folder` of
  [`ConformFix()`](https://ijapesigan.github.io/rProject/reference/ConformFix.md).
  [`Send()`](https://ijapesigan.github.io/rProject/reference/Send.md) no
  longer stops on a line over 80 characters: `make lint` and
  [`Verify()`](https://ijapesigan.github.io/rProject/reference/Verify.md)
  check it.

### Changed

- A change-set log lists its files under “Files in this change set”
  (“New”, “Edited”, “Generated by make (not sent)”, “Delete”).
  [`Send()`](https://ijapesigan.github.io/rProject/reference/Send.md),
  [`Verify()`](https://ijapesigan.github.io/rProject/reference/Verify.md),
  and `Log(update = TRUE)` still read “Files to update in Overleaf” and
  “Delete in Overleaf”: old logs stay as they are, and a log that is
  open during the upgrade still sends.
- [`ConformFix()`](https://ijapesigan.github.io/rProject/reference/ConformFix.md)
  writes the log only, with the files of the send, and prints the next
  step (`send.sh`, `--fixup` for a pushed log).
- Internal: `.UploadListed()`, `.UploadMessage()`, `.UploadSubject()`,
  and `.UploadSet()` are `.SendListed()`, `.SendMessage()`,
  `.SendSubject()`, and `.SendSet()`.

## rProject 0.0.124

### Added

- [`Test()`](https://ijapesigan.github.io/rProject/reference/Test.md)
  and `make test [PARTS=4] [FILTER=<regex>] [INSTALLED=TRUE]` (package
  and talk Makefiles): the test files run in parts, each part its own R
  process, with one summary line
  (`Test(): 4 parts, 212 files, 30 s: [ FAIL 0 | WARN 0 | SKIP 12 | PASS 1527 ]`);
  a failed test or a part that does not finish stops `make`. The files
  are spread by the times of the last run, kept in the user’s cache
  folder. `R CMD check` is unchanged.

## rProject 0.0.123

### Changed

- One path to the public repositories: `.sim/make.sh` (`make project`,
  then `make release`). `pub.sh`, `build-docs.sh`, and
  `build-rproject.sh` choose and order the projects, run `make.sh` on a
  clone of each private repository through the new `release-run.sh` (a
  Slurm job where `sbatch` exists), and read the CI; none has a
  `git push` of its own. `pub-job.sh` is removed. A set’s projects are
  now built with `make all`, not with the lighter lint or build steps.
- The global instructions (hard rule 2): a public repository is pushed
  only by the project’s `.sim/make.sh`, and only when the user says so;
  an agent never runs `make auto` or `git push` against one. “Publishing
  by hand” is removed. `rollout <set> auto` runs `make.sh` per project.
- [`Public()`](https://ijapesigan.github.io/rProject/reference/Public.md)
  stops when the push would delete a workflow of the public repository
  (the check the three scripts made themselves).
- [`Build()`](https://ijapesigan.github.io/rProject/reference/Build.md)
  reads `RCMDCHECK_ERROR_ON` (`never`, `error`, `warning`, `note`) for
  `R CMD check`; unset, nothing changes. `build-rproject.sh` sets
  `note`, and with an image whose rProject is older runs `make all` once
  without a push first.
- `build-docs.sh` and `build-rproject.sh`: `DRY_RUN=1` is `make.sh`’s
  `PUSH=0` (`make all`, no push).
- `rp test` covers `release-run.sh`.

## rProject 0.0.122

### Changed

- Sends are automatic: a change set goes to the private repository once
  its checks pass, with no second approval; the approval is that of the
  spec or plan. The global instructions (hard rule 2, “send”, the end of
  a reply), `keywords.md`, and the vignettes say so. Pushes to a share
  or a public repository still wait for the user’s word. Spec
  `2026-12-22-send-workflow`.
- `verify.sh` picks up the user’s pushes from Overleaf at every pull,
  with no “O2G” keyword: a file the project did not change is copied
  into the project, a file changed on both sides is left alone and
  named, each commit that is not a send gets a row in `index.md`, and
  one line is printed (`O2G: 2 commits, 3 files`). “O2G” now asks for
  the pull.
- [`Send()`](https://ijapesigan.github.io/rProject/reference/Send.md)
  prints `overwrites: <file> (<commit> <subject>)` for each listed file
  that the user changed in the private repository since the session’s
  first pull and that the send replaces (argument `base`;
  `.SendOverwritten()`). A send may overwrite: history is the way back.
- “EX” is retired; “wrap” is the one end of a session. `rp wrap` without
  a topic writes `claude.txt` only.

### Fixed

- `rp` on NFS, run from `.verify`: `changed_files` no longer refreshes
  the clone’s index (a pull then rewrote every file of the clone, the
  running script among them, and
  [`Send()`](https://ijapesigan.github.io/rProject/reference/Send.md)
  stopped), and `rp` runs its scripts from a copy outside the clone.

## rProject 0.0.121

### Changed

- An `organize` project may list its own top-level files (the scope’s
  table, such as `tracker.tsv`) in `.setup/organize/folders.tsv`, next
  to its own folders.
  [`Conform()`](https://ijapesigan.github.io/rProject/reference/Conform.md)
  then takes the file as standard, and the folder map of `AGENTS.md`
  lists it;
  [`Tree()`](https://ijapesigan.github.io/rProject/reference/Tree.md)
  reports folders only. Spec `2026-12-22-standardize-existing`.

## rProject 0.0.120

### Added

- `rp wrap <topic>`: the end of a session in one command. It stops when
  the log has a `TODO`, or the handoff is out of date or over 3 KB; then
  it writes `claude.txt`, runs `send.sh`, and reports the result. Spec
  `2026-12-21-workflow`.
- `rp papers`: the first three papers of man-status’s dashboard, and the
  deadlines within 30 days, counted from the due date.
- `rp test`: tests of the `rp` scripts on throwaway projects with local
  git remotes.

### Changed

- `rp start` works in every project, from any of its folders, in at most
  60 lines: the pull, pending pushes, files that differ from `.verify`,
  the handoff’s “Waiting for the user” and “Next”, the to-do list, the
  repositories, a warning when `/scratch` is over 70% of its file count,
  and the papers.
- One public release a month, and no rollout only to raise the version
  (`.setup/ai/project.md`, `keywords.md`).

## rProject 0.0.119

### Added

- A project type `grant` (`type <- "grant"` and `sponsor <- "nih"` in
  `project.R`), for grant applications: private (no `make auto`), with
  the attachments of an NIH R21 as `.Rtex` files (headings and rules, no
  text), `grant.dcf` (dates, budget), `limits.tsv`, a checklist, and a
  log of AI use. The user writes the aims and the research strategy.
  Spec `2026-12-21-grant-type`.
- [`GrantCheck()`](https://ijapesigan.github.io/rProject/reference/GrantCheck.md)
  (`make grantcheck`): the attachments’ PDFs against the limits (pages,
  lines, paper, fonts, margins, file names), what is missing, the days
  left, and the budget cap.
- [`GrantRefs()`](https://ijapesigan.github.io/rProject/reference/GrantRefs.md)
  (run by `make latex` in a grant): one numbered reference list for all
  attachments, since the bibliography is a separate PDF.

### Changed

- [`AIGlobal()`](https://ijapesigan.github.io/rProject/reference/AIGlobal.md)
  also installs `keywords.md` in `~/.claude/`.

## rProject 0.0.118

### Added

- A project type `review` (`type <- "review"`), for the peer reviews
  (`Review-*`): local only, with no git, no send, and no publishing. Its
  reports are in `.setup/latex/`, its dates and state in
  `.setup/review/review.dcf`, and the manuscript in `confidential/`,
  which agents never open. `make review` compiles the reports. Spec
  `2026-12-21-project-types`.
- [`ReviewIndex()`](https://ijapesigan.github.io/rProject/reference/ReviewIndex.md)
  (`make reviewindex`): the reviews of the work folder, in
  `Review-index.md`.

### Changed

- [`Send()`](https://ijapesigan.github.io/rProject/reference/Send.md),
  [`Share()`](https://ijapesigan.github.io/rProject/reference/Share.md),
  `Upload()`,
  [`Verify()`](https://ijapesigan.github.io/rProject/reference/Verify.md),
  [`Public()`](https://ijapesigan.github.io/rProject/reference/Public.md),
  and `verify.sh` stop in a review, and in a project whose
  `.setup/repo/private-github.md` is `none` (`verify.sh` used
  `jeksterslab-psu/<project>` for `none`).
- The agents report what the user needs to act on, with no word limit
  (from the `/doctor` prompt audit). The `o2g-watch` agent and script
  are removed: agents send, and the user pulls into Overleaf. Spec
  `2026-12-21-prompt-audit`.
- A new keyword, “wrap”: the handoff and the send in one step.
- `repo-status.sh` leaves out the peer reviews: `repos.md` goes to
  GitHub.

## rProject 0.0.117

### Changed

- `lib-organize` is renamed `organize-lib`: the “lib inbox” keyword
  (`rp lib-inbox`, `.setup/scripts/rp-lib-inbox.sh`) reads
  `<work>/organize-lib` by default, and the structure vignette names it.
  Spec `2026-12-17-organize-lib-rename`.

## rProject 0.0.116

### Added

- A project type `organize` (`type <- "organize"` and
  `scope <- "<scope>"` in `project.R`), for the projects that coordinate
  one category of projects (`organize-lib`, `organize-man`,
  `organize-cran`, `organize-docker`, `organize-talk`): the `common` set
  and the `cv` layout, private (no `make auto`), with `inbox/`, `hold/`,
  and `tables/`. Spec `2026-12-17-organize-template`.
- Each scope adds an `AGENTS.md` section
  (`inst/ai/section-organize-<scope>.md`) and its table, written once
  (`filed.tsv`, `tracker.tsv`, `queue.tsv`, `images.tsv`, `talks.tsv`).
  A project’s own needs go in `.setup/organize/local.md` (added to the
  end of `AGENTS.md`) and `.setup/organize/folders.tsv` (known to
  [`Tree()`](https://ijapesigan.github.io/rProject/reference/Tree.md)
  and the folder map); `make` writes both once and never overwrites
  them.
- [`OrganizeStatus()`](https://ijapesigan.github.io/rProject/reference/OrganizeStatus.md)
  (`make organize`): the open items of the project’s tables.

## rProject 0.0.115

### Changed

- The rhub workflows run a copy of the container’s own pak, first on the
  library path: 0.0.114 compiled pak from source, which failed in eight
  jobs whose images have no libcurl headers, and put the throwaway
  library last, so pak’s worker process still loaded the pak being
  rebuilt (rhub 2 `valgrind`). Spec `2026-12-16-rhub-pak-copy`.

## rProject 0.0.114

### Changed

- The rhub workflows run pak from a throwaway library (`/tmp/pak-lib`):
  pak is in rProject’s `Imports`, so its plan rebuilds pak in the user
  library while it runs, and the 0.0.113 fix (install the CRAN pak
  first) did not stop the corrupt `pak.rdb` in rhub 1 `nosuggests` and
  rhub 2 `valgrind`, `gcc-asan`. Spec `2026-12-15-rhub-pak-throwaway`.

## rProject 0.0.113

### Changed

- The rhub workflows install pak from CRAN first unless the installed
  pak is already the CRAN copy (it was a development or r-lib build):
  pak is in rProject’s `Imports`, so its plan rebuilt a pak that was not
  the CRAN copy while it ran, and some jobs failed with a corrupt
  `pak.rdb`. Spec `2026-12-15-rhub-pak-self`.

## rProject 0.0.112

### New

- Every spec has `Date: YYYY-MM-DD. Status: <word>` on line 3, with the
  word `draft`, `approved`, `done`, `shelved`, or `dropped`.
  `.setup/scripts/spec-status.sh` lists the open specs (`draft`,
  `approved`, or no valid word); `rp start` shows the count.
  [`Spec()`](https://ijapesigan.github.io/rProject/reference/Spec.md)
  writes the line with `draft`. One pass over the 166 specs, against the
  logs and this file; the undecided ones are listed for the user. Spec
  `2026-12-15-spec-status`.

## rProject 0.0.111

### Changed

- The rhub workflows replace a development pak before pak installs the
  dependencies: the `valgrind` job of the memory checks failed when pak
  replaced itself (`pak.rdb` is corrupt). Spec `2026-12-14-rhub-pak`.

## rProject 0.0.110

### New

- [`LibInbox()`](https://ijapesigan.github.io/rProject/reference/LibInbox.md)
  scans an inbox of full texts, `.bib`, and `.ris` files against the
  `lib-*` entries and writes a table of actions;
  [`LibInboxFile()`](https://ijapesigan.github.io/rProject/reference/LibInboxFile.md)
  files the approved rows (a dry run unless `write = TRUE`).
  `rp lib-inbox` and the keyword “lib inbox”. Spec
  `2026-12-14-lib-inbox`.

### Changed

- [`LibAdd()`](https://ijapesigan.github.io/rProject/reference/LibAdd.md)
  takes arXiv DOIs (DataCite), never overwrites an entry file, and
  cleans Crossref records: line breaks and tags in titles, XML entities,
  missing given names, people listed twice, names in capitals, and a
  book’s year `number` and first `edition`.

## rProject 0.0.109

### New

- `.setup/scripts/rp <command>` (rProject only), run from `.verify`:
  `rp start` prints the start report (pull, detached runs, handoff,
  to-do list, repository status), and `rp status` takes short project
  names and sets and only reads. Script-first rule in the global
  instructions. Specs `2026-12-14-rp` and `2026-12-14-lib-inbox`
  (draft).

### Changed

- `repo-status.sh` takes `RP_ROOT`, the project, when it runs from
  another folder.

## rProject 0.0.108

### Changed

- CRAN workflow templates (`check-standard`, `check-full`,
  `check-oldrel`, `test-coverage`, `rhub-2-memory`): the lock’s snapshot
  pins packages on Linux only (`use-public-rspm` too); Windows and macOS
  install CRAN’s binaries, as CRAN users do. A package whose
  `SystemRequirements` names GSL gets `brew install gsl` on macOS and
  RcppGSL before the other dependencies on Windows (dynr’s
  `configure.win` calls it; RcppGSL links Rtools’ GSL).
  `Config/rProject/ci-ignore` in `DESCRIPTION` lists pak refs for
  packages that some R versions cannot install
  (`dynr=?ignore-before-r=4.5.0`); the checks then run with
  `_R_CHECK_FORCE_SUGGESTS_=false`. A matrix row below the package’s
  `Depends: R (>= x)` skips its install and check. Spec
  `2026-12-13-ci-soft-dependencies`.

## rProject 0.0.107

### New

- `.setup/scripts/pub.sh <set>` (rProject only; sets `lib`, `cran`,
  `devel`, `docker`, `rproject`, `sif`, `all`) publishes the changed
  projects of a set from their private repositories on the local
  machine’s Slurm queue (keyword “pub ”). The projects come from
  `.setup/ai/repos.md`; a project is built only when a file its public
  export keeps changed since the public repository’s newest commit. Each
  one is a Slurm job (`.setup/scripts/pub-job.sh`): `make clean`
  (`CLEAN=0` skips it), `make project`, lint, for packages `make build`
  (R CMD check, failing on a warning) and `make docs`, the secret scan,
  and `make auto`’s steps; an export with nothing to commit is a skip.
  The public CI builds the LaTeX, pkgdown, Quarto, coverage, and the
  images from `make clean`. Then it waits for Make Project on each push
  and, per set, rebuilds rProject’s bibliographies (`lib`), waits for
  the images (`docker`) or `make all` (`cran`, `devel`), runs
  `build-rproject.sh` (`rproject`), or builds `docs.sif` (`sif`).
  `--dry-run` lists the selection.

### Removed

- `.setup/scripts/build-lib.sh` (Roar): “build lib” is now “pub lib”
  (`pub.sh lib`; `--bib-only` for the bibliographies only).

## rProject 0.0.106

### Fixes

- The house check `file-name` failed in CI on every copy in `R/` of a
  library in `.setup/r-dependencies/<lib>/` (processLM: 22 files),
  because the public export leaves out those folders.
  [`Dependencies()`](https://ijapesigan.github.io/rProject/reference/Dependencies.md)
  (`make`) now writes the library names to
  `.setup/r-dependencies/libs.txt` and keeps it in the export (the
  folder’s `.gitignore` becomes `*`, `*/`, `!libs.txt`); the check reads
  the names from the folders and from `libs.txt`. A project with
  libraries sends the two files with its next change set.

## rProject 0.0.105

### New

- [`Share()`](https://ijapesigan.github.io/rProject/reference/Share.md)
  (`share.sh <image> <stem>`) also shares the Word copy
  ([`LatexWord()`](https://ijapesigan.github.io/rProject/reference/LatexWord.md))
  and its PDF, in `<stem>/word/` of the share repository, for co-authors
  who edit in Word. Both are made at every share, from the same clean
  copy; the share stops before it commits when the Word copy is not
  complete. `share.sh <image> <stem> noword` (the environment variable
  `RPROJECT_SHARE_WORD=FALSE`) shares without them.
  [`SharePull()`](https://ijapesigan.github.io/rProject/reference/SharePull.md)
  and the check in
  [`Share()`](https://ijapesigan.github.io/rProject/reference/Share.md)
  ignore `word/`: a returned Word copy goes through
  [`WordPull()`](https://ijapesigan.github.io/rProject/reference/WordPull.md).
- The Word copy writes the notes for the co-authors
  (`% NOTE (name): ...` lines) as Word comments by that name, on the
  next paragraph; consecutive lines of one author make one comment.
  [`WordPull()`](https://ijapesigan.github.io/rProject/reference/WordPull.md)
  leaves those comments out of its list.

## rProject 0.0.104

### Fixes

- A slow test of
  [`LatexClean()`](https://ijapesigan.github.io/rProject/reference/LatexClean.md)
  expected no `changes` package in the clean copy; since 0.0.103 the
  copy loads it again for the co-authors. The test now checks that it
  does. Only the tests changed.

## rProject 0.0.103

### New

- The clean copy of a document
  ([`LatexClean()`](https://ijapesigan.github.io/rProject/reference/LatexClean.md),
  [`Share()`](https://ijapesigan.github.io/rProject/reference/Share.md))
  keeps notes for the co-authors: a line that holds only a comment
  starting with `NOTE` (`% NOTE (Ivan): ...`) stays whole, in the clean
  and the tracked copy. Its text is not read as markup, so a note can
  name `\added` or `\todo`. All other comments are dropped as before.
- The clean copy of a document that loads `changes`, `todonotes`, or
  `rproject-revision` loads `changes` and `todonotes` again, with their
  default settings, so that the co-authors’ `\added`, `\deleted`,
  `\replaced`, and `\todo` compile in the share project. The copy
  compiled only without them.

## rProject 0.0.102

### New

- The clean copy of a manuscript
  ([`LatexClean()`](https://ijapesigan.github.io/rProject/reference/LatexClean.md),
  [`Share()`](https://ijapesigan.github.io/rProject/reference/Share.md))
  shows the text of `\added` and the new text of `\replaced` in blue,
  for co-authors and reviewers. The `.tex` has it as `\new{...}`,
  defined in the preamble. Once the changes are accepted in the source,
  the copy is black. The `[clean]` view of `rproject-revision` shows the
  same blue. The Word copy stays black.

## rProject 0.0.101

### Fixes

- [`Profile()`](https://ijapesigan.github.io/rProject/reference/Profile.md)
  writes `.Rprofile` for every project. Without a `DESCRIPTION`
  (`lib-*`, `docker-*`, the CV) it wrote none, so `make` ran the
  rProject in the image, not the one in the project’s `.library`.
- The docker template includes `send.sh`, which `make send` needs.
- `verify.sh` puts `.verify` on the default branch of the private
  repository. `send.sh` stopped when the clone was on no branch.
- `make-install.R`, `make-project.R`, and three texHelper files have one
  argument per line, so
  [`Lint()`](https://ijapesigan.github.io/rProject/reference/Lint.md)
  passes on them in the projects, and `make lint` does not rewrite them.

## rProject 0.0.100

### New

- Word copies for co-authors who do not use LaTeX:
  [`LatexWord()`](https://ijapesigan.github.io/rProject/reference/LatexWord.md)
  (`make word FILE=<stem>`) converts the
  [`LatexClean()`](https://ijapesigan.github.io/rProject/reference/LatexClean.md)
  copy of a document with pandoc, with the title page, APA citations and
  references, equations, numbered tables and figures (as PNG, TikZ
  pictures too), and the numbers of cross-references. An apa7 document
  in journal mode is converted in manuscript mode. It stops when a
  table, a figure, or a citation is missing from the Word file. The
  output is in `.setup/latex/clean/<stem>-word/`, with the PDF, which is
  the real version.
- [`WordPull()`](https://ijapesigan.github.io/rProject/reference/WordPull.md)
  (`make wordpull FILE=<stem> DOCX=<file>`) lists the tracked changes
  and comments of a returned Word copy, and the edits made without Track
  Changes, to be ported into the source.

### Fixes

- [`LatexClean()`](https://ijapesigan.github.io/rProject/reference/LatexClean.md)
  drops the markup settings of the `changes` package
  (`\setdeletedmarkup{}` and the like), and inlines only the body of a
  standalone TikZ file. A manuscript with either did not compile as a
  clean copy.

## rProject 0.0.99

### Patch

- [`Verify()`](https://ijapesigan.github.io/rProject/reference/Verify.md)
  accepts `none` in `.setup/repo/private-overleaf.md` (a project without
  an Overleaf mirror). It failed the Repo info check.
- [`LatexClean()`](https://ijapesigan.github.io/rProject/reference/LatexClean.md)
  writes the page numbers in the clean copy of a response letter
  (`\pg{<key>}` and `\pp{<key>}`) and drops their definitions. The clean
  letter did not compile, because the copy does not load
  `rproject-revision`.
- [`Share()`](https://ijapesigan.github.io/rProject/reference/Share.md)
  removes the folder of a document that was renamed or archived (no
  source in `.setup/latex/`) from the share repository, unless the
  co-authors changed it after the last share, and drops its row in
  `share-state.tsv`.
- The logs write a file name with a space in backticks, and
  [`Verify()`](https://ijapesigan.github.io/rProject/reference/Verify.md),
  `Upload()`, and
  [`Send()`](https://ijapesigan.github.io/rProject/reference/Send.md)
  read a name in backticks whole. They cut it at the first space.

## rProject 0.0.98

### Patch

- [`Send()`](https://ijapesigan.github.io/rProject/reference/Send.md)
  runs
  [`SecretScan()`](https://ijapesigan.github.io/rProject/reference/SecretScan.md)
  on the listed files before it copies or commits anything, and stops if
  one holds a token or is a secret file by its name (`.Renviron`,
  `*secrets*`). `make verify` scans only after the push.
- [`Send()`](https://ijapesigan.github.io/rProject/reference/Send.md)
  adds the log’s files by name, so a new log, spec, or note is sent
  although the `.gitignore` (which shapes the public export) lists its
  folder, and it stops when git did not add a listed file. In 0.0.97
  such files were left out without a message.
  [`Share()`](https://ijapesigan.github.io/rProject/reference/Share.md)
  adds the figures although a global `.gitignore` lists PDFs.
- A literal non-ASCII character in a test is now an escape (the
  Non-ASCII Check failed on it).

## rProject 0.0.97

### New

- GitHub primary (spec `2026-12-10-github-primary.md`): the agent
  commits and pushes a change set to the private repository after the
  user’s approval, so there is no upload folder to upload by hand.
  [`Send()`](https://ijapesigan.github.io/rProject/reference/Send.md)
  (`make send TOPIC=<topic> [FIXUP=TRUE]`) commits the log’s files to
  `.verify` with the log’s commit message;
  `.setup/scripts/send.sh <image> <topic> [--fixup]` runs it on the
  host: pull, `make send`, push, `make verify RECORD=TRUE`. A project
  with an Overleaf mirror then pulls in Overleaf.
- Clean copies for co-authors:
  [`Share()`](https://ijapesigan.github.io/rProject/reference/Share.md)
  (`make share FILE=<stem>`) puts the
  [`LatexClean()`](https://ijapesigan.github.io/rProject/reference/LatexClean.md)
  copy of a manuscript in the share repository
  (`.setup/repo/share-github.md`; clone in `<work>/share/<project>/`),
  and
  [`SharePull()`](https://ijapesigan.github.io/rProject/reference/SharePull.md)
  (`make sharepull FILE=<stem> [DONE=TRUE]`) writes the co-authors’
  edits to `.setup/latex/clean/<stem>-incoming/` (diff, commits, their
  version, a latexdiff PDF) and records them as ported.
  `.setup/repo/share-state.tsv` holds the share commit each manuscript
  is in step with;
  [`Share()`](https://ijapesigan.github.io/rProject/reference/Share.md)
  refuses while edits are unported.
  `.setup/scripts/share.sh <image> <stem> [share|pull|done]` runs them
  on the host.
- The rules (global `AGENTS.md`, `keywords.md`, the project `AGENTS.md`
  template): hard rule 2 allows pushes to the private repositories after
  approval; “send” and the sharing round; upload folders only for
  projects not yet on 0.0.97.

### Changes

- `Upload()` shares its file selection with
  [`Send()`](https://ijapesigan.github.io/rProject/reference/Send.md)
  (`.UploadListed()`).

## rProject 0.0.96

### New

- One argument per line, a house rule (guide 002, `r.md`): a call or a
  function definition that does not fit on one line puts each argument
  (formal) on its own line. A call that fits keeps its arguments on one
  line; one argument may hug the parentheses, and the unnamed values of
  [`c()`](https://rdrr.io/r/base/c.html) may share a line (matrix rows).
- `make lint` checks it (`.LintRArgLines`, rule `arg-lines`; a warning,
  or an error with `lint_error <- TRUE`), in `.R` files and in the R
  chunks of `.Rtex`, `.Rmd`, and `.qmd` files.
- `make style`
  ([`Style()`](https://ijapesigan.github.io/rProject/reference/Style.md))
  fixes the `.R` files first (`.StyleArgLines()`: line breaks after `(`,
  after commas, and before `)`; formals aligned after `function(`), then
  styler sets the indent. A call with a tab or a non-ASCII character on
  a line it would break is left for the lint. Generated files
  (`R/RcppExports.R`) are skipped.

## rProject 0.0.95

### New

- The template type `cv` (`type <- "cv"`), for a private CV project:
  LaTeX and knitr, the entries as data in `.setup/cv/` (a private
  folder), no R package, and no public repository. Its `Makefile` has no
  package or site targets, and `make auto`, `make release`, and
  `make clone` stop with a message.
  [`AI()`](https://ijapesigan.github.io/rProject/reference/AI.md) writes
  a “CV” section.
- `.setup/latex/sty/rproject-revision.sty` (`man` and `talk`, kept in
  Overleaf): tracked changes and the page numbers of a response letter.
  `\usepackage[clean]{.setup/latex/sty/rproject-revision}` (with its
  path: `latexmkrc` does not search `.setup/`) or `[tracked]` sets the
  view of the manuscript, `\revlabel{<key>}` writes the page of a
  revision, and in the letter (`[letter]`) `\pg{<key>}` and `\pp{<key>}`
  print it.
- texHelper 0.0.3: `.RevisionPages()` reads those pages, and
  `.RevisionPagesTex()` writes them as LaTeX definitions for the letter,
  with a note when they are missing or stale.

### Fixes

- [`LatexClean()`](https://ijapesigan.github.io/rProject/reference/LatexClean.md):
  a document that cites nothing (a supplement) no longer stops it, and a
  response letter that loads `rproject-revision` is not one of its
  documents.
- The tests of `.ConformGitignore()` are skipped on Windows, as those of
  `.PublicExport()` are (`git check-ignore --stdin`; `make` runs on
  Linux). They failed in R-CMD-check-standard and R-CMD-check-full of
  0.0.94.

## rProject 0.0.94

### Fixes

- `make latex`
  ([`LatexMake()`](https://ijapesigan.github.io/rProject/reference/LatexMake.md),
  `KnitrOptionsDefault()`): an error in an R chunk, and so a failing
  test in a LaTeX test document, stops `make`. knitr printed it in the
  PDF and went on, and
  [`LatexMake()`](https://ijapesigan.github.io/rProject/reference/LatexMake.md)
  ran
  [`LatexKnit()`](https://ijapesigan.github.io/rProject/reference/LatexKnit.md)
  in [`try()`](https://rdrr.io/r/base/try.html). A chunk that shows an
  error on purpose sets `error = TRUE`.
- `Load()` (`.setup/load/load.R`, a kept file): loads the compiled code
  (`src/<pkg>.so`) and its registered `.Call` routines, after the
  namespaces of the `LinkingTo` packages. The LaTeX test documents of
  packages with C++ showed false errors
  (`object '_betaMC_MCScreenLM' not found`). Without the compiled file,
  a message.
- `make log`, `make fixup`, `Upload()`,
  [`Verify()`](https://ijapesigan.github.io/rProject/reference/Verify.md),
  and
  [`Template()`](https://ijapesigan.github.io/rProject/reference/Template.md)
  use one rule for the template files kept in Overleaf
  (`.TemplateKept()`). `make log` no longer lists a file that `Upload()`
  drops (`.setup/scripts/.gitignore`).
- `make log` lists `latexmkrc`, `project.Rproj`, and the documented
  `data/*.rda` as new when the private repository does not have them,
  and no longer lists the library copies that
  [`Dependencies()`](https://ijapesigan.github.io/rProject/reference/Dependencies.md)
  writes in `R/`.
- [`Quarto()`](https://ijapesigan.github.io/rProject/reference/Quarto.md)
  stops before the render, and says what to link or copy, when
  `_quarto.yml` needs `quarto.bib` and there is no `bib.bib`.
- [`Conform()`](https://ijapesigan.github.io/rProject/reference/Conform.md):
  `index.qmd` is a standard top-level file.
- `repo-status.sh` (`make status`): no non-ASCII character, and
  `grep -q` reads a here-string, not a pipe (ShellCheck SC2337). The
  Non-ASCII Check and Shell Check runs of 0.0.93 failed on them.

### New

- [`Template()`](https://ijapesigan.github.io/rProject/reference/Template.md)
  writes a root `.gitignore` in `man` and `talk` projects, once, when it
  is missing; it never overwrites one.
  [`Conform()`](https://ijapesigan.github.io/rProject/reference/Conform.md)
  has the rules `gitignore-missing` (fix) and `gitignore-private`
  (decide: a private folder that the file does not exclude).
- The texHelper files are uploaded, compared, and listed in projects
  whose `.setup/latex/*.Rtex` call one of their functions, so the
  documents compile in Overleaf too.

### Documentation

- Simulation style guide: export the thread variables in the shell
  script that starts R, not in `sim.R`.

## rProject 0.0.93

### New

- rProject has an example in the folders that packages and manuscripts
  use, as one chain that `make all` runs: `.setup/data-raw/normal.csv`,
  `data-process-normal.R` (the new data set `normal`),
  `data-analysis-mle-normal.R` (saves
  `.setup/data-dependencies/mle_normal.rda`), and
  `rProject-011-example.Rtex`, which reports the estimates and runs the
  new external and benchmark tests. `.setup/r-dependencies/` has one
  library copy (`.Vech()` from linearAlgebra). The examples stay in
  rProject:
  [`Template()`](https://ijapesigan.github.io/rProject/reference/Template.md)
  does not copy them.
- `inst/template/folders.tsv` has a column `example`: the example file
  in rProject, or the reference project (linearAlgebra for C++, manCTMed
  for simulations). `vignettes/structure.Rmd` shows it.

### Fixes

- `data-analysis-mle-normal.R` and `data-analysis-mle-exponential.R`
  follow the R style guide (no
  [`return()`](https://rdrr.io/r/base/function.html), `pkg::fn()`, named
  arguments).

## rProject 0.0.92

### Fixes

- `make lint` (`exports`) and
  [`Conform()`](https://ijapesigan.github.io/rProject/reference/Conform.md)
  (`test-name`): the test file of an export may be named after the R
  file that defines it (`R/<pkg>-<stem>.R` to `test-<pkg>-<stem>.R`), as
  well as after the function in kebab case. Acronyms garbled the kebab
  name (`SimSSMVARFixed` to `sim-ssmvar-fixed`), so existing tests were
  reported missing (11 in simStateSpace; 5 real mismatches remain
  there). The message names the file-based name first
  (`.LintTestNames()`).
- `make log`
  ([`Log()`](https://ijapesigan.github.io/rProject/reference/Log.md)):
  the files in `.setup/r-dependencies/` (library copies and their
  `.gitignore`) are regular files and go under “New” or “Edited”; the
  “Linked from functions (do not upload)” section is gone.
  [`ConformFix()`](https://ijapesigan.github.io/rProject/reference/ConformFix.md)
  no longer lists them as links to refresh. bootStateSpace’s push missed
  `.gitignore` because of it.
- `make lint` (`tex-macro`): `\renewcommand{\baselinestretch}` is a
  setting, not a macro, and is no longer flagged (6 findings per
  project, in the session and zzz `.Rtex`).

### New

- `Upload()` names the files that `make project` writes and drops them
  from the folder (“Written by make project, not uploaded”).
  [`Verify()`](https://ijapesigan.github.io/rProject/reference/Verify.md)
  has a new check, “Upload folder” (warning only): the change set’s
  upload folder holds a file the log does not list, or one that
  `make project` writes. The global instructions say never to add a file
  to an upload folder by hand.
- [`Conform()`](https://ijapesigan.github.io/rProject/reference/Conform.md):
  a `*-zzz-references.Rtex` outside rProject is a `fix` row (rule
  `references-rtex`, delete in Overleaf): the references PDF of the
  whole library belongs only in rProject (`lib-apa.Rtex`,
  `lib-reading.Rtex`). Each project deletes its copy with its next
  change.
- `make status` (`repo-status.sh`, every template): `SET=all` (every
  folder with `project.R`); the flag `unverified` (the private `main` is
  not the `.verify` HEAD: a push not verified or pulled) and
  `no-verify`; `DRIFT=1` lists the `jeksterslab-psu` repositories no
  project names, public repositories that are missing, moved, or
  archived, and folders without `.setup/repo/`; `WRITE=1` writes the
  table, with the Overleaf project and the last verified push, to
  rProject’s `.setup/ai/repos.md` (private, generated). lib-\* are not
  flagged `unpublished` (no `DESCRIPTION`). The global instructions
  point agents to `repos.md`.

### Removed

- rProject’s own
  `.setup/{cpp,data-analysis,data-dependencies,data-process,data-raw,r-dependencies,r-miscellaneous,tests-benchmark,tests-external,vignettes}/.gitignore`
  and the old `.setup/r-miscellaneous/texTools/` (in `removed.tsv` since
  0.0.71; texHelper replaced it).

## rProject 0.0.91

### Templates

- `.sim/make.sh` (written once, `inst/template/once/sim-make.sh`): the
  job takes the project folder’s name when it starts
  (`scontrol update JobName=`), so `squeue` tells the builds of several
  projects apart; it waits in the queue as `make`, and a name given with
  `sbatch -J` or `SBATCH_JOB_NAME=` is kept.
  `SBATCH_JOB_NAME=<name> sbatch make.sh` (read by `sbatch`, so the name
  shows in the queue too; it combines with `PUSH=`, `CLEAN=`, …) is a
  new usage line, and the first is now `sbatch -A open make.sh`. A
  project gets the new copy by hand
  ([`Conform()`](https://ijapesigan.github.io/rProject/reference/Conform.md)
  flags the old one as `sim-make`); the rollout also brings the copies
  without the 0.0.88 and 0.0.89 changes up to date.
- `build-lib.sh` (rProject only): the `make all` job of each lib is
  named after the lib (was `build-lib`).

## rProject 0.0.90

### Fixes

- `make conform` without `LINT=` no longer fails with `lint = lint`: GNU
  make has a built-in `LINT = lint`, which `$(or ${LINT},FALSE)` passed
  to R. Every logical flag in the Makefile templates (`LINT`, `TESTS`,
  `REMOTE`, `RECORD`, `FIXUP`, `UPDATE`) is now `TRUE` only when set to
  `TRUE`, and `FALSE` otherwise, so neither a make built-in nor an
  environment variable reaches R as code. The `Makefile` is a kept file:
  each project gets it at its next `make project`, and Overleaf with its
  next upload. From the lib-\* rollout of 0.0.89.
- [`SizeCheck()`](https://ijapesigan.github.io/rProject/reference/SizeCheck.md)
  (`make sizecheck`): a file with a binary extension (`pdf`, `epub`,
  images, `rds`, `rda`, archives, office files, fonts) counts as binary.
  About a quarter of the reference PDFs in the lib-\*
  `.setup/notes/pdf/` have no NUL byte in their first 8000 bytes, so
  they counted as editable text and 11 libs failed the 7 MB limit.

## rProject 0.0.89

### Templates

- `.sim/make.sh` (written once, `inst/template/once/sim-make.sh`):
  `CLEAN=1` also removes `vignettes/<name>` for every
  `.setup/vignettes/<name>.orig`, so every precompiled vignette is
  knitted again
  ([`VignettesPrecompile()`](https://ijapesigan.github.io/rProject/reference/VignettesPrecompile.md)
  knits only missing ones; they stayed stale). New `CLEAN_DATA=1`
  (opt-in, independent of `CLEAN`): before `make project`, it removes
  every `*.Rds` under `.setup/data-process/` and `.setup/data-analysis/`
  (as `DataAnalysis(clean = TRUE)`) and `data/*.rda` when
  `.setup/data-process/` has an `.R` script, and prints the number of
  files removed; `make all` then reruns every script. The header warns
  that this can take hours and more than the job’s `--time`, `--mem`,
  and CPUs. A project gets the new copy by hand
  ([`Conform()`](https://ijapesigan.github.io/rProject/reference/Conform.md)
  flags the old one as `sim-make`). From manEmotionMultipleTimescales.

### Documentation

- The private-inputs rule (R style guide, new section Data Scripts; the
  structure vignette): the private repository holds every private input
  the data scripts read, and a script without one reports it with
  [`message()`](https://rdrr.io/r/base/message.html) and returns, never
  an error, so `FRESH=1 CLEAN_DATA=1` reproduces every result and the
  public CI still runs `make all`.

## rProject 0.0.88

### Templates

- `.sim/make.sh` (written once, `inst/template/once/sim-make.sh`):
  `CLEAN=1` runs `make clean`
  ([`Clean()`](https://ijapesigan.github.io/rProject/reference/Clean.md))
  in the image before `make project`, so `CLEAN=1 sbatch make.sh` cleans
  everything `make all` regenerates, then builds and publishes;
  `CLEAN_FILES` may name folders. `SIF` defaults to the project’s image:
  the `<name>.sif` that `.sif/pull.sh` builds, then
  `~/work/sif/<project folder in lower case>.sif`, then `docs.sif`; the
  job prints the image it uses. A project gets the new copy by hand
  ([`Conform()`](https://ijapesigan.github.io/rProject/reference/Conform.md)
  flags the old one as `sim-make`). From manEmotionMultipleTimescales.

## rProject 0.0.87

### Fixes

- `make latexclean` on Windows: `.LatexCleanFind()` takes a name as
  absolute when it starts with `/`, a drive letter (`C:/`, `C:\`), or
  `\\` (a network path), not only `/`. The Windows R CMD checks of
  0.0.85 and 0.0.86 failed on it.
- `build-docs.sh`, `build-lib.sh`, and `build-rproject.sh` (rProject
  only): `grep -q` reads a here-string or a process substitution, not a
  pipe (ShellCheck SC2337: under `pipefail`, the command before
  `grep -q` can die of SIGPIPE, so the SSH alias check could pick
  `github-<owner>` when github.com works). The Shell Check of 0.0.86
  failed on it.

## rProject 0.0.86

### Templates

- `.setup/latex/r-scripts/tests.R`, `tests-benchmark.R`, and
  `tests-external.R` (kept files): a test file that skips at the top
  ([`testthat::skip_on_cran()`](https://testthat.r-lib.org/reference/skip.html)
  outside `test_that()`, as the test-skips spec puts it) no longer stops
  `make all` at `latex` with `Reason: On CRAN`. The scripts catch the
  skip, report `Skipped <file>: <reason>`, and go on; other errors still
  stop the build. They follow `NOT_CRAN` as the caller sets it: with
  `NOT_CRAN=true` every test runs. Each project gets them at its next
  `make project`, and Overleaf with its next upload. From fitVARMxID
  1.1.0 (Slurm job 58050681).

## rProject 0.0.85

### New

- [`LatexClean()`](https://ijapesigan.github.io/rProject/reference/LatexClean.md)
  and `make latexclean` (`FILE=<stem>` for one document): for each LaTeX
  document in `.setup/latex/` that loads `changes`, a folder
  `.setup/latex/clean/<stem>/` that compiles on its own, for co-authors
  or a journal. It holds the `.tex` with the changes accepted (`\added`
  and `\replaced` keep the new text; `\deleted`, `\todo`, `\comment`,
  and the revision anchors `\revlabel` go; the block from
  `% begin revision support` to `% end revision support` goes), without
  comments; its figures (`figures/`) and local styles; a `bib.bib` with
  only the entries the clean or the tracked view cites; the `.bbl` and
  the PDF; and `<stem>-tracked.pdf`, with the changes marked and the
  notes hidden. Also `.setup/latex/clean/<stem>.zip`. The source is the
  knitted `.tex` in `detritus/tex/`, so the copy needs no R; each copy
  is compiled without the project’s `latexmkrc`, and
  [`LatexClean()`](https://ijapesigan.github.io/rProject/reference/LatexClean.md)
  stops on LaTeX errors, undefined citations or references, and missing
  files. From manEmotionMultipleTimescales (EMO-2026-2640): the
  `changes` package’s own `final` option fails on `\textit` and
  `\boldsymbol` inside `\added` (v4.2.1).
- `.setup/latex/clean/` is a private folder (`folders.tsv`): its own
  `.gitignore` keeps it out of the public repository, and
  [`Verify()`](https://ijapesigan.github.io/rProject/reference/Verify.md),
  [`SizeCheck()`](https://ijapesigan.github.io/rProject/reference/SizeCheck.md),
  the house lint, and
  [`Conform()`](https://ijapesigan.github.io/rProject/reference/Conform.md)
  skip it.

### Templates

- `Makefile` (package, lib, talk, docker; tier 2): the `latexclean`
  target. Each project gets it at its next `make project`, and Overleaf
  with its next upload.
- `AGENTS.md` (manuscripts): the target in the Make targets table and
  the Manuscript section.

## rProject 0.0.84

### Templates

- texHelper (tier 2) formats values for `\rinline{}`: `.FormatNum()`
  gains `big` (thousands separator, `75,404` in text or `1{,}746.21` in
  math) and `missing` (returned for `NULL` and non-finite elements;
  default `"NA"`, as before), and prints a value that rounds to zero
  without a minus sign; its defaults give the old output, and it stays
  vectorized. New: `.FormatP()` (`= .035`, `< .001`), `.FormatCi()`,
  `.Stars()` and `.StarsPad()` (significance marks, padded with
  `\phantom` for table columns), `.NumberWords()` (counts below ten in
  words), `.IsMissingValue()`, and `.InlineMissing()` (every inline
  value prints `??` when the results are absent, so a document whose
  results are held back from the public repository still compiles). From
  manEmotionMultipleTimescales, which wrote them for the EMO-2026-2640
  revision.

### Documentation

- `latex.md` and `figures-tables.md` (and their `.Rtex` sources) name
  the formatters and the values-chunk pattern; the “Helpers” line of
  `figures-tables.md` says texHelper (it said texTools).

## rProject 0.0.83

### Templates

- `Makefile` (package, talk, lib, docker; tier 2): a new target `tikz`
  runs
  [`LatexTikzCompile()`](https://ijapesigan.github.io/rProject/reference/LatexTikzCompile.md),
  and `vignettes` depends on it, so `make all`, `make build`,
  `make release`, and `.sim/make.sh` draw the TikZ figures before they
  precompile the vignettes. A fresh copy (the private repositories track
  no `.setup/latex/figures/`) stopped at vignettes that copy
  `fig-vignettes-*.png` (“Model diagrams not found: run `make latex`
  first”; cran-simStateSpace’s `lcm-sr`, `lcs`, `starts`, `lin-growth`,
  `ri-clpm`), because `build` ran before `latex`. Each project gets the
  `Makefile` at its next `make project`, and Overleaf with its next
  upload.
- `.setup/scripts/verify.sh` (package, talk, lib, docker; tier 2) is
  quiet: the git output goes to `<work>/tmp/YYYY-MM-DD-verify.log`, and
  it prints one line (or the failure and the log). rProject’s private
  copy had it since `4fe4e24`, but the template did not, so
  `make project` reverted it. The docker copy also reads
  `.setup/repo/private-github.md`, as the others do.

## rProject 0.0.82

### Templates

- `.setup/load/load.R`: `Load()` attaches the packages in the project’s
  `Depends` (those that are installed) before it sources the R scripts,
  as [`library()`](https://rdrr.io/r/base/library.html) of the package
  does. OpenMx evaluates its algebra operators (`vech()`,
  `mxRobustLog()`) from the search path, so the internal-tests documents
  of fitVARMxID and metaDyn failed
  (`could not find function "mxRobustLog"`), and stopped once both
  packages check that OpenMx is attached. `load.R` is a kept file: each
  project gets it with its next upload.

## rProject 0.0.81

### Templates

- `.setup/vignettes/session.Rmd.orig` comes from the template (tier 2,
  written by `make project`; `{{project}}` is the package name): one for
  cran and rProject (knitr), one for man and talk (Quarto). Each project
  kept its own copy (49 copies, 9 variants, none customized). Its
  `date:` is the render time,
  `format(Sys.time(), '%Y-%m-%d %H:%M:%S', tz = 'UTC')` with ” UTC”: the
  time `make all` knits the precompiled vignette. The man and talk form
  gains the Packages section. The old form
  ([`library(pkg)`](https://rdrr.io/r/base/library.html), bare
  [`sessionInfo()`](https://rdrr.io/r/utils/sessionInfo.html),
  `system("...")`, `#` headings) failed the 0.0.80 house checks, so Make
  Project stopped before it pushed the generated files and every other
  workflow failed on the missing `NAMESPACE` (nine devel-\*
  repositories, 2026-11-26); devel-gammaADF’s copy named
  `linearAlgebra`.
- `.setup/scripts/image-lock.sh` runs under `set -Eeuo pipefail` (the
  house `sh-strict` warning in every project); a missing lock or field
  is still empty.

## rProject 0.0.80

### Templates

- `.setup/latex/r-scripts/tests.R`, `tests-external.R`, and
  `tests-benchmark.R` wrap the
  [`lapply()`](https://rdrr.io/r/base/lapply.html) over the test files
  in [`invisible()`](https://rdrr.io/r/base/invisible.html). Knitr
  printed its value (the
  [`source()`](https://rdrr.io/r/base/source.html) results of every test
  file) in one `kframe`, which grew past TeX’s largest dimension
  (“Dimension too large” at `\end{kframe}` in devel-mxHelper’s
  `<pkg>-zzz-tests-internal`).
- The docker template’s `.setup/readme/README.Rmd` prints the render
  time under the `# owner/image` heading (“Updated 2026-11-26 14:03:00
  UTC.”): in the public repository, the time of the last Make Project
  run.

### Lint

- `nolint`: a block start, `# nolint start: <rules>. Reason: <why>`,
  passes as a note like a one-line `# nolint:`; without a reason it
  stays a warning. `# nolint end` is no longer listed (devel-mxHelper
  had 20 warnings, 10 of them `end` lines).

## rProject 0.0.79

### Sites

- [`Site()`](https://ijapesigan.github.io/rProject/reference/Site.md)
  moves the private files aside into a folder inside the project, and
  stops if a move fails: 0.0.77 used
  [`tempfile()`](https://rdrr.io/r/base/tempfile.html) in `/tmp`, and a
  move from another filesystem failed without an error, so pkgdown still
  rendered the files. `.github/copilot-instructions.md` goes aside too
  (pkgdown renders `.github/*.md`). After the build, `pkgdown/` loses
  `AGENTS`, `CLAUDE`, `CLAUDE.local`, and `copilot-instructions` as
  `.html` and as `.md` (pkgdown’s Markdown copies). The public `pkgdown`
  branch of 0.0.78 still had `AGENTS.md`, `CLAUDE.md`, and
  `copilot-instructions.html`/`.md`; the next PUB of each package
  removes them.

### Templates

- `.sim/make.sh` in every project type (package, talk, lib, docker),
  with `.sim/.gitignore` (`inst/template/once/sim-gitignore`): each
  written once, when missing; a simulation keeps its own `.gitignore`.
  The talk set no longer lists `.sim/.gitignore`. `folders.tsv` lists
  `.sim/` for every type.
- `.sim/make.sh`: `PUSH=0` runs `make all` only (no secret scan, no
  `make auto`); `FRESH=1` clones the private repository
  (`.setup/repo/private-github.md`, over SSH, the `github-<owner>` alias
  when `~/.ssh/config` has it) into `tmp/fresh-<repo>-<job>/` next to
  the project (`FRESH_DIR=`) and builds that clone, so a PUB publishes
  the pushed state. It replaces the scratch `lib-make.sbatch`.

### Verify

- `.LinkedSources()` returns paths with `/` on every OS: on Windows,
  [`normalizePath()`](https://rdrr.io/r/base/normalizePath.html) and
  [`file.path()`](https://rdrr.io/r/base/file.path.html) mixed
  backslashes and `/`, and R-CMD-check-standard and -full of 0.0.78
  failed (`test-rProject-verify-linked-dot.R`).

## rProject 0.0.78

### Templates

- `manifest.tsv` lists `.setup/scripts/clone-private.sh` and
  `.setup/scripts/clone-overleaf.sh` (set `common`, tier 2): the files
  were in `inst/template/common/` without a row, and the manifest test
  failed in the public Make Project of 0.0.77.
- `.sim/make.sh` is written only in a package (a project with
  `DESCRIPTION`), as the test helpers are: in 0.0.77 a talk project’s
  `.sim/` got one too, outside the manifest, and the template test
  failed.

### Documentation

- [`vignette("structure")`](https://ijapesigan.github.io/rProject/articles/structure.md)
  lists the “status ” keyword (0.0.76), which the AI-instructions test
  requires.

## rProject 0.0.77

### Sites

- [`Site()`](https://ijapesigan.github.io/rProject/reference/Site.md)
  moves the private `AGENTS.md`, `CLAUDE.md`, and `CLAUDE.local.md`
  aside while
  [`pkgdown::build_site()`](https://pkgdown.r-lib.org/reference/build_site.html)
  runs (pkgdown renders every top-level `.md` and ignores
  `.Rbuildignore`), and removes the `AGENTS.html`, `CLAUDE.html`, and
  `CLAUDE.local.html` that earlier builds left in `pkgdown/`. Every
  package needs a PUB after this release to take the pages off its site.
  The pub-check agent fails on these pages.

### Coverage

- [`Coverage()`](https://ijapesigan.github.io/rProject/reference/Coverage.md)
  runs covr with `NOT_CRAN=true` (restored on exit). covr does not set
  it, so
  [`testthat::skip_on_cran()`](https://testthat.r-lib.org/reference/skip.html)
  skipped most tests in a non-interactive `make all`: coverage read 0%
  to 41% under Slurm (98% with `NOT_CRAN=true`).

### Templates

- The `Makefile` of every template runs `make project` first in
  `make all` and `make clone` (so `make auto` too): a fresh Overleaf
  copy with only `.setup/scripts/project.R` failed in `lint` and in
  `clone`.
- New `.sim/make.sh` template (`inst/template/once/sim-make.sh`),
  written by
  [`Template()`](https://ijapesigan.github.io/rProject/reference/Template.md)
  when a package has `.sim/` and no `make.sh`: `set -Eeuo pipefail`; the
  project above `.sim/` by default (`PROJECT=`, `SIF=` override); the
  `~/work` bind (and `/scratch/ibp5092` where it exists); 1 CPU, 4 GB,
  one BLAS thread, `OPENBLAS_CORETYPE=Haswell`; `CLEAN=1` removes
  `vignettes/session.Rmd`, `vignettes/vignettes.bib`, and
  `${CLEAN_FILES}`; `make project`, then `make release`, which stops at
  the first failure (no `rm -rf .git`).
  [`Conform()`](https://ijapesigan.github.io/rProject/reference/Conform.md)
  flags a copy that differs (`sim-make`, to decide); chained jobs go in
  `.sim/make-<name>.sh`.
- rhub workflows: a step before “Install dependencies” sets
  `PKG_PLATFORMS=source` on a container that is not Ubuntu, so pak
  builds from source instead of taking Posit’s Fedora binaries, which
  need libraries r-hub’s R builds lack (`libRlapack.so`,
  `libopenblasp.so.0`; quadprog, nloptr, then lavaan, lme4).

### Lint

- `.LintRExports()` no longer stops on an export without an `.Rd`: the
  finding is “no .Rd” (the `\value` and `\examples` checks are skipped).

### Verify

- “Listed files”: a label bullet is no longer read as a file.
  `- New: <file>`, `- Edited: <file>`, and `- Delete: <file>` take the
  next word as the file (`Delete:` lists a deletion); other labels
  (`Records:`, `Spec:`, `Image:`, …) name no file. A file name followed
  by `:` (`- Makefile: ...`) is still a file.
- “Deletions” also fails when the pushed commit deleted a file the list
  does not name (a listed folder covers its files): betaLB `2e09a4b`
  deleted the wrong four files and passed.
- “Linked files” compares `.setup/r-dependencies/<lib>/` with the pushed
  state of each library, `R/` of the `.verify` clone of the library
  project next to the project (`<lib>`, `devel-<lib>`, or `cran-<lib>`),
  and falls back to the functions clone.

### Bibliography

- [`LibAdd()`](https://ijapesigan.github.io/rProject/reference/LibAdd.md):
  a Crossref value nested one level deeper (Selya 2012’s `issue`) gave
  `number = {list(2012)}`; the entry now reads `2012`.

### Scripts

- `o2g-watch.sh` takes the upload folder (fourth argument; default the
  newest `<work>/upload/*-<project>-*/`). A push whose subject differs
  but whose files equal the upload folder’s (`cmp`) prints
  `match-files <sha> <subject>` and exits 0: Overleaf prefills the
  previous subject. The global instructions and the o2g-watch agent say
  what to do with it.

### Clone

- New host scripts `clone-private.sh` (private repository,
  `jeksterslab-psu`, over SSH) and `clone-overleaf.sh` (Overleaf
  project), next to `clone.sh` (public). Each reads `.setup/repo/` or
  takes an argument, clones into a new folder, and never pushes.
  `clone-overleaf.sh` sets the clone’s push URL to `no-push` and keeps
  the Overleaf token in git’s credential helper for `git.overleaf.com`
  only, in `~/work/.overleaf/git-credentials` (asked once; `DRYRUN=TRUE`
  shows the command).

## rProject 0.0.76

### Lint

- `.LintLocked()` accepts a flat `.setup/cpp/<lib>-<name>.cpp` whose
  header (first five lines) has `// edit .setup/cpp/<lib>-...`: a copy
  of another library’s C++ file is no longer a `cpp-file-name` error
  (nBootstrap and processLM hold a flat `linearAlgebra-vech-dot.cpp`).

### Status

- `.setup/scripts/repo-status.sh` and `make status` (`SET=<type>` or
  `PROJECTS="a b"`) report each project’s private and public version,
  tag, and flags. New agent `repo-status`; new keyword “status” and a
  “start” rule in the AI instructions.

## rProject 0.0.75

### Tests

- `withr` is in `Suggests`: the line-length tests of 0.0.74 call
  [`withr::local_envvar()`](https://withr.r-lib.org/reference/with_envvar.html),
  and `R CMD check` warned about an undeclared dependency in `tests/`,
  which failed the R-CMD-check workflows of 0.0.74.

## rProject 0.0.74

### Lint

- [`Lint()`](https://ijapesigan.github.io/rProject/reference/Lint.md)
  stops on a `line_length_linter` finding (a line over 80 characters) in
  a package project (types `cran` and `rProject`, guessed from the
  project when `project.R` has no `type`). The public CI lint runs with
  `LINTR_ERROR_ON_LINT: true` and fails on one, while `make lint` only
  printed it, so `make all` and `make auto` released a project that then
  failed CI. The findings are printed first; `LINTR_ERROR_ON_LINT=false`
  switches the check off.
- `make upload` (`Upload()`) refuses to build the folder when an `.R`
  file in it has a line over 80 characters.
- [`Verify()`](https://ijapesigan.github.io/rProject/reference/Verify.md)
  has a new check, “Line length” (package projects): a pushed `.R` file
  with a line over 80 characters fails.

### AI instructions

- `AGENTS.md`: the `.setup/r-dependencies/` section now says the files
  are byte-identical copies of the source library projects (regular
  files, not Overleaf links) and how to change them; the package section
  tells agents to read the lint output and keep lines at 80 characters
  or fewer.

## rProject 0.0.73

### Lint

- `named-args`: a forwarded `...` (or `..1`) is not a positional
  argument also when the callee is defined in another file (0.0.70
  handled only the callee in the same file: the text of an expression
  argument is empty in the parse data, so `first` is now the first
  terminal token).

### Build

- [`BuildIgnore()`](https://ijapesigan.github.io/rProject/reference/BuildIgnore.md)
  lists `^cran-comments\\.md$` by default (R CMD check notes it as a
  non-standard top-level file).

## rProject 0.0.72

### Tests

- `test-rProject-template-files.R`: `folders.tsv` lists `cran` for
  `.setup/data-raw/`, so the test expects it present (28 pass). No code
  change; the release makes the fix public.

## rProject 0.0.71

### Helpers

- The template ships texHelper, not texTools:
  `.setup/r-miscellaneous/texHelper/texHelper-*.R`, every function of
  the texHelper library (the files are copies of its `R/`; texHelper is
  the source). The figure helpers (`.FigSave()`, `.FigSize()`,
  `.FigTheme()`, `.OkabeIto()`, `.GifFrames()`, `.GifWrite()`) are now
  texHelper’s; `GifFrames()` and `GifWrite()` gained the dot (they are
  internal).
- `texHelper-preamble-combined-dot.R` defines `.PreambleCombined()`, the
  function the Rtex templates call. The old name,
  `texHelper-preamble-biblatex-combined-dot.R`
  (`.PreambleBiblatexCombined()` and an alias), had a path of 108 bytes
  in the tarball, over the portable limit of 100 (a note in
  `R CMD check`); `.PreambleBiblatexCombined()` is gone.
- `removed.tsv` lists the 11 old `texTools-*.R` paths, so `make` deletes
  them.
- Lint: the `object_usage_linter` exemption matches `^texHelper-`
  (rProject and `lint.yml`).

## rProject 0.0.70

(One release: 0.0.69 was pushed to the private repository only; its
changes ship here.)

### Lint

- `exports`: an exported operator (`%||%`) matches its Rd alias
  (`\alias{\%||\%}`) and skips the test-file check (its name is not a
  file name).
- `named-args`: a forwarded `...` (or `..1`) is not a positional
  argument.
- `file-name` and `cpp-file-name` exempt locked copies of another
  library (the files `make` copies from `.setup/r-dependencies/<lib>/`
  and `.setup/cpp/<lib>/`, and `<lib>-<name>` files for a declared
  `<lib>`); new internal `.LintLocked()`.

### Verify

- `.VerifyRecord()` fills the pending row of `index.md` whose summary is
  the pushed commit’s subject (two fix-ups of one log no longer swap
  rows); with no match it fills the first pending row as before.

### Upload set

- New internal `.UploadSet()`: an upload folder holds no manifest tier 2
  file except `.gitignore`, `latexmkrc`, `Makefile`, and
  `project.Rproj`, and the nested `.gitignore` files (made by hand in
  Overleaf), except those in `.github`, `.setup/repo`, and
  `.setup/scripts`, which `make` writes. `Upload()` and
  [`ConformFix()`](https://ijapesigan.github.io/rProject/reference/ConformFix.md)
  use it.
- [`Conform()`](https://ijapesigan.github.io/rProject/reference/Conform.md)
  rules `upload-tier2` (a tier 2 file in an unpushed upload folder:
  `fix`,
  [`ConformFix()`](https://ijapesigan.github.io/rProject/reference/ConformFix.md)
  removes it from the folder; in a pushed one: `info`) and
  `pushed-tier2` (a tier 2 file in the pushed private repository:
  `info`, deleting it in Overleaf is optional).

### Clean

- [`Clean()`](https://ijapesigan.github.io/rProject/reference/Clean.md)
  no longer deletes `latexmkrc` or the `.setup/notes` folder (they held
  a project’s kept `latexmkrc` and private notes such as `claude.txt`).
  [`LatexCompile()`](https://ijapesigan.github.io/rProject/reference/LatexCompile.md)
  and
  [`LatexTikzCompile()`](https://ijapesigan.github.io/rProject/reference/LatexTikzCompile.md)
  remove `latexmkrc` afterwards only when they copied it.

### Conform

- New
  [`Conform()`](https://ijapesigan.github.io/rProject/reference/Conform.md)
  (`make conform`): compares a project with the standard (the manifest
  of its type, `make tree`, the file set of a `reference` project,
  strays such as `main.tex`, the files every package has, test names of
  the exports through `.LintKebab()`, file names and one function per
  file with locked copies exempt, `lint_error <- FALSE`, the lock,
  `.setup/repo/`) and returns the findings as `fix`, `decide`, or
  `info`; a finding the reference has too is not reported.
  `remote = TRUE` adds a read-only check of the private repository.
- `Conform(lint = TRUE, tests = TRUE)`
  (`make conform LINT=TRUE TESTS=TRUE`) also runs the real `make lint`
  and
  [`devtools::test()`](https://devtools.r-lib.org/reference/test.html)
  (same R, no Apptainer call) and reports each lint message, house row,
  and test failure as a `decide` row (rules `lint`, `tests`), with the
  test counts; raw output saved in `log_dir` (a temporary folder by
  default).
  [`ConformFix()`](https://ijapesigan.github.io/rProject/reference/ConformFix.md)
  takes the same arguments for a final re-check (never run otherwise).
- New
  [`ConformFix()`](https://ijapesigan.github.io/rProject/reference/ConformFix.md)
  (`make conform FIX=TRUE`): writes the `fix` rows (never overwrites;
  removes strays only with `remove = TRUE`, never a locked copy), adds a
  “Structure audit additions” section to the log (a fix-up when the log
  was pushed), fills the upload folder, and reports the drift between
  the upload folder and the project.
- `inst/template/once/citation-default.txt`: the default
  `inst/CITATION`.

## rProject 0.0.69

### Library

- [`LibAdd()`](https://ijapesigan.github.io/rProject/reference/LibAdd.md)
  takes the abstract from PubMed when Crossref has none (`.LibPubMed()`,
  `.LibPubMedAbstract()`); the questions name the source (PubMed ID) or
  say that neither has one.
- New
  [`LibAbstractReport()`](https://ijapesigan.github.io/rProject/reference/LibAbstractReport.md):
  lists the `@Article` entries without an abstract in each `lib-*`
  project.
- `inst/ai/section-library.md`: every new entry gets an abstract
  (Crossref, PubMed, publisher page, then ask).

## rProject 0.0.68

### Verify

- `Verify(record = TRUE)` writes the “Pushes” row in the order of the
  log’s own header (`Commit | Date | Result` or
  `Date | Commit | Result`), fills a pending row wherever `(pending)`
  sits in it, and replaces the last cell of the index row whatever it
  holds (it used to fill only an empty cell, so `not pushed` stayed).

### Fix-ups

- New
  [`FixUp()`](https://ijapesigan.github.io/rProject/reference/FixUp.md)
  (`make fixup TOPIC= SUMMARY=`): adds a fix-up section (commit message
  and file lists), a pending Pushes row, and a pending index row to the
  topic’s log.
- New `Upload()` (`make upload TOPIC= [FIXUP=TRUE]`): builds the upload
  folder from the log’s lists; never overwrites an existing folder.

## rProject 0.0.67

### Templates

- `rhub-1-essential.yml`: the `nosuggests` job no longer rebuilds the
  vignettes, because that image has no Suggests packages (no rmarkdown).

### Scripts

- `build-docs.sh`, `build-lib.sh`, and `build-rproject.sh` write their
  details to `<work>/tmp/*.log` and print one summary line; `verify.sh`
  logs to `<work>/tmp/*-verify.log`.

### AI instructions

- The keyword procedures (`build docs`, `build lib`, `build rProject`,
  `CI`, `rollout`, `sim status`, `EX`) and the Token tips table moved
  from `.setup/ai/global/AGENTS.md` to `.setup/ai/global/keywords.md`
  (16 KB to 12 KB). The handoff is capped at 3 KB.

## rProject 0.0.66

### LaTeX

- `lib-apa` compiles again, with all its entries. A long bibliography
  fills pdfTeX’s high memory, so
  [`LatexCompile()`](https://ijapesigan.github.io/rProject/reference/LatexCompile.md)
  now sets `extra_mem_top`; `extra_mem_bot`, set since 0.0.57, could not
  help.
- A failed PDF now fails `make latex` in CI:
  [`LatexMake()`](https://ijapesigan.github.io/rProject/reference/LatexMake.md)
  no longer hides the error in
  [`try()`](https://rdrr.io/r/base/try.html), so a stub PDF is not
  published.

### Websites

- One GitHub Pages site: pkgdown at the root, Quarto under `/quarto/`.
  The Quarto Pub workflow is removed (`inst/template/removed.tsv`).
- The `talk` set gains `latex`, `make`, `pkgdown-gh-pages`, and
  `quarto-gh-pages`.

### Logs and checks

- [`Log()`](https://ijapesigan.github.io/rProject/reference/Log.md) and
  [`Verify()`](https://ijapesigan.github.io/rProject/reference/Verify.md)
  date a push in the user’s time zone (`RPROJECT_TZ`, by default
  `America/New_York`), not UTC.
- [`Log()`](https://ijapesigan.github.io/rProject/reference/Log.md)
  lists new files under `.setup/latex/figures/psu/`, leaves out
  `.setup/todo/`, and no longer proposes deleting `.setup/repo/` files
  that are only missing locally.
- `o2g-watch.sh`: one failed connection no longer ends the watcher.
- Non-ASCII, shellcheck, and lint findings on the public checks are
  fixed.

### Style

- The R and Rcpp guides: every function has complete roxygen, unexported
  functions use `@noRd`, and the rules for helper libraries and their
  copies. `make lint` does not check this yet.

## rProject 0.0.65

### Tools in `~/work`

- Where `~/work` exists, a symlink or a folder, the tools rProject
  installs live in `~/work/tools` and are linked from home, so a small
  home quota holds only the links. `install.sh --move` moves what is
  installed; `--list` shows where each tool lives. Quarto, tmux, and
  pfetch stay in `~/.local`.
- New `install.sh cli`: fzf, zoxide, bat, fd, eza, and delta, as static
  builds, which also run on an old GLIBC.
- New `inst/shell/setup-machine.sh` sets up a machine on the host: the
  tools, the dotfiles, and `make local`.
- Antigravity (`agy`, the command line tool only) joins the machine
  tools, with the shell startup files kept as they were. The Gemini CLI
  leaves: `install-gemini.sh` is gone. To remove it from a machine:
  `npm uninstall -g --prefix ~/.local `[`@google`](https://github.com/google)`/gemini-cli`.

### Dotfiles

- rProject builds the dotfiles, from `inst/dotfiles`.
  [`ConfigFiles()`](https://ijapesigan.github.io/rProject/reference/ConfigFiles.md)
  no longer clones `ijapesigan/dotfiles`; its `repo` argument is
  replaced by `check`. It runs `inst/shell/install-dotfiles.sh`, which
  needs no R and keeps each file it replaces in `~/.dotfiles-backup`.
- **`make build`, so `make all`, no longer installs the dotfiles**: a
  package build should not rewrite a shell setup. `make dotfiles` does.
- Fixes: `shell` pointed to a missing image; `exec`, which shadowed the
  builtin, is now `ax`; the vi cursor settings move to `~/.inputrc`,
  where they work; fastfetch runs only where it can; Vim’s aliases file
  has its right name; Vim’s packages are pinned.
- A short bash prompt with the host, folder, git status, last error, and
  a marker inside a container. fzf and zoxide are used if present.
  Longer history. `~/.bash-local` is for one machine’s settings.

### Apptainer binds

- Written Apptainer commands and scripts bind `~/work` and, on Roar,
  `/scratch/ibp5092`. A bare `-B ~/work` fails where `~/work` is a
  symlink, so the form is `-B ~/work:$(readlink -f ~/work)`.
  `APPTAINER_BIND` in `~/.bash-variables` covers interactive shells;
  `apptainer build` must run without it, and `build-docs.sh` removes it.

### Publishing

- New `make release`: `make all`, the secret scan, then `make auto`,
  stopping at the first failure.
- New `.setup/scripts/build-rproject.sh` and the “build rProject”
  keyword: publish from a verified private push, with `make all` on a
  compute node. It refuses a version that is not above the public one,
  and stops on any error, warning, or note from `R CMD check`.
- `build-docs.sh` builds the images as a Slurm job (`BUILD=host` to
  override) and runs from a copy of itself.

### README and site

- New
  [`Badges()`](https://ijapesigan.github.io/rProject/reference/Badges.md):
  `make readme` writes the badges in every project type: the workflows,
  from `.github/workflows`, and the DOI, from `inst/CITATION` (not the
  `10.0000/0000000000` placeholder). Other badges in the block, such as
  CRAN status, stay. Review-only tiers are labeled, and tier 5 has none.
- [`Site()`](https://ijapesigan.github.io/rProject/reference/Site.md)
  sets pkgdown’s `url` from the public repository.

### Agents

- Agent files in `inst/ai/agents/`, installed by `make aiglobal`:
  `build-docs`, `verify`, `o2g-watch`, `pub-check`, `ci-watch`,
  `rollout`, and `sim-status`, on cheaper models. New keywords: “CI”,
  “rollout”, “sim status”, and “build rProject”.
- New
  [`vignette("agents")`](https://ijapesigan.github.io/rProject/articles/agents.md),
  “Working with AI Agents”.
- Global instructions gain the session habits: one release per session,
  long jobs detached, upload folders final once given, and never editing
  a running script. Each project’s `AGENTS.md` points to rProject as
  pushed.

### Overleaf

- `.PreambleBiblatexCombined()`, which every `.Rtex` uses on Overleaf
  (no rProject there), is in a kept file: `make` wrote it, so it never
  reached Overleaf, and deleting its old copy stopped the compile.
- New `inst/shell/overleaf-check.sh` compiles a project’s `.Rtex` files
  as Overleaf does: from a copy of the private repository, without
  rProject.

### CI

- Least-privilege `permissions:` on every template workflow that lacked
  them.
- r-hub tier 5, after its first run: `c23`, `clang16` to `clang20`,
  `gcc15`, `noremap`, `rhel7`, and `centos7` leave, because they stop
  before the package is checked (`vctrs` or `pak` does not load).
  `rhel8` and `rhel9` install `cmake`, which `fs` needs.
- `ggplot2` joins `Suggests`, which clears the `R CMD check` warning
  from `test-rProject-figures.R`.

## rProject 0.0.64

### Style guides

- New guides: shell, Make, and CI (007) and simulation (008), with the
  agents’ copies in `.setup/ai/style/`. Seeds come from `taskid`,
  `repid`, and a numbered attempt; each project lists the failures that
  allow a new seed. The default run is a SLURM job array of blocks, with
  replications in series inside each and sizes taken from measurements;
  GNU Parallel on a whole node is the exception.
- [`Lint()`](https://ijapesigan.github.io/rProject/reference/Lint.md)
  warns on a shell script without a shebang or strict mode, a Makefile
  recipe that calls `apptainer`, and a workflow action at a moving
  branch.
- Workflow templates use release tags, with one version of each action.

### r-hub checks

- The r-hub workflows of `cran-*` projects and rProject, the testbed,
  are grouped in five tiers. Essential (CRAN’s flavors, `donttest`,
  `nosuggests`) and Memory (sanitizers, including `m1-san` on macOS,
  `valgrind`, `rchk`; for `src/`, and always in rProject) run at every
  PUB. Numerics and Compilers also run at every PUB, for review only.
  Other platforms (deprecated containers, `rhel`, `centos7`, `s390x`)
  run by hand.
- Containers r-hub lists as deprecated move out of the regular runs, in
  favor of current ones (`ubuntu-gcc16`, `gcc16`, `clang23`).

### Notation

- Guide 005 gains a form rule: a symbol’s meaning can change per paper,
  its form cannot (scalars plain italic, vectors bold lowercase,
  matrices bold uppercase; `\boldsymbol{W}` is a named exception). The
  default transition matrix is now `\boldsymbol{B}`. The differential is
  upright with a thin space: `\, \mathrm{d} t`. Existing packages and
  papers keep their symbols until next reused.

### Tests

- [`testthat::test_that()`](https://testthat.r-lib.org/reference/test_that.html)
  names its arguments (`desc`, `code`), in rProject, the template, and
  the R guide;
  [`Lint()`](https://ijapesigan.github.io/rProject/reference/Lint.md) no
  longer exempts it, so each project’s tests change at its cleanup push.

### Safer publishing

- [`Public()`](https://ijapesigan.github.io/rProject/reference/Public.md)
  stops, before anything is published, when `origin` is not the
  repository in `.setup/repo/public-github.md`. The template’s
  `clone.sh` stops at the first error: a failed `git clone` no longer
  goes on to remove `.git`.
- [`SecretScan()`](https://ijapesigan.github.io/rProject/reference/SecretScan.md)
  stops on a folder that does not exist, instead of reporting no
  findings.

### Verify

- A push with no file list of its own (a fix-up) compares the files of
  its commit instead of passing with “0 files match”. A difference is a
  warning, and an empty commit warns that nothing was checked.
- Files named `secretscan` are compared; secret files are still never
  compared.
- New check “Linked files”: a note when `.setup/r-dependencies/` differs
  from the functions clone. New check “Full text” in `lib-*` projects: a
  warning for an added entry with no full text, and for a file that
  matches no entry.

### Library

- [`LibFullTextReport()`](https://ijapesigan.github.io/rProject/reference/LibFullTextReport.md)
  lists the entries without a full text across all `lib-*`, and the
  files that match no entry. A work with no copy in any format goes in
  `.setup/notes/no-full-text.txt`. `LibAdd(write = TRUE)` reminds you to
  upload the full text.

### Linked files

- [`Linked()`](https://ijapesigan.github.io/rProject/reference/Linked.md)
  and `make linked` compare `.setup/r-dependencies/` with the functions
  clone.
  [`Log()`](https://ijapesigan.github.io/rProject/reference/Log.md)
  lists these files under “Linked from functions” (refresh the link; do
  not upload), and the agent instructions say how to change them.
- [`Dependencies()`](https://ijapesigan.github.io/rProject/reference/Dependencies.md)
  and `make-install.R` delete a helper set’s old copies in `R/` before
  copying, so a helper renamed or deleted in functions is not built. A
  set named after the package is left alone.

### Fixes

- [`PkgRepo()`](https://ijapesigan.github.io/rProject/reference/PkgRepo.md)
  falls back to the source repository when `distro` is out of reach
  ([`LibPaths()`](https://ijapesigan.github.io/rProject/reference/LibPaths.md)
  may leave only a project’s `.library`), so
  [`PkgProject()`](https://ijapesigan.github.io/rProject/reference/PkgProject.md)
  no longer stops there. On Windows it returns the repository’s root:
  [`install.packages()`](https://rdrr.io/r/utils/install.packages.html)
  adds `bin/windows/contrib` itself, so the old URL could not be read.
  Slow tests running on CI since 0.0.63 found both.
- The
  [`Template()`](https://ijapesigan.github.io/rProject/reference/Template.md)
  atomic-write tests skip on Windows (they test POSIX rename and file
  modes), and the slow
  [`BibLib()`](https://ijapesigan.github.io/rProject/reference/BibLib.md)
  test skips there too (it finds no `.bib` files; cause not looked at).
- [`Lint()`](https://ijapesigan.github.io/rProject/reference/Lint.md)
  and the lint workflow stop reporting two false positives:
  `object_usage_linter` on the `texTools` helpers, and
  `commented_code_linter` on the template’s smoke test. Long lines in
  the templates are wrapped. The lint workflow fails on any lintr
  finding, so these kept it red.

### Sites and workflows

- Every pkgdown site and the `lib-*` and rProject Quarto books show the
  author’s affiliation in the footer.
- Docker workflow templates: `softprops/action-gh-release@v2`;
  `repo-token` removed (not an input of `docker/build-push-action`).
- rProject sets `lint_error <- TRUE`.

## rProject 0.0.63

### Style guides and lint

- New guides: Rcpp (003), LaTeX (004), LaTeX math with the shared
  notation (005), Markdown (006), figures and tables (009), and talks
  (010), with the agents’ copies in `.setup/ai/style/` and a test page,
  `.setup/quarto/math/math.qmd`. The global instructions point to them.
- [`Lint()`](https://ijapesigan.github.io/rProject/reference/Lint.md)
  adds the house checks of the guides for R, C++, LaTeX, and Markdown,
  and prints one table of findings. R and C++ checks warn until a
  project sets `lint_error <- TRUE` in `.setup/scripts/project.R`; LaTeX
  and Markdown checks always warn. Talks (type `talk`) run the rules
  kept in talks only. `make all` runs `make lint` first; the lint
  workflow runs the checks.
- `make style` inserts braces in C++ (`InsertBraces`).
- rProject’s own R code follows the guide: `pkg::`, named arguments,
  braces, no [`return()`](https://rdrr.io/r/base/function.html), and
  `@return` and `@examples` on every export.

### Tests

- Tests skip by capability: `.SkipSlow()` now runs on CI as well as on
  request, and `.SkipIfMissing()` is new.
  [`Template()`](https://ijapesigan.github.io/rProject/reference/Template.md)
  writes `tests/testthat/helper-<pkg>.R` and `test-<pkg>-smoke.R` once,
  when missing.
- The `check-*`, `make`, `make-all`, and `test-coverage` workflows set
  `NOT_CRAN`; the r-hub CRAN-like checks do not.

### Figures

- `.setup/r-miscellaneous/texTools/` in the template holds `.Tabular()`,
  `.Round()`, `.Array()`, the Okabe-Ito palette, the size presets
  (`.FigSize()`), the ggplot2 theme, `.FigSave()`, `GifWrite()`, and
  `GifFrames()`.
- [`LatexTikzCompile()`](https://ijapesigan.github.io/rProject/reference/LatexTikzCompile.md)
  makes a PNG at 300 dpi next to each diagram (`pdftoppm`).

### Tools

- `make agents` installs the agents’ command line tools into
  `~/.local/bin` on the host (`UPDATE=TRUE` updates them).

### Fixes

- [`Template()`](https://ijapesigan.github.io/rProject/reference/Template.md)
  writes files atomically. Written in place, a `make-project.R` that
  replaced itself while running went on reading the new file from the
  old file’s size, which could stop `make project` with a parse error,
  or run the wrong code.
- The template’s `texTools-preamble-biblatex-combined-dot.R` is now
  `texTools-preamble-combined-dot.R`: its path in the tarball was 106
  bytes, over the portable limit of 100, which gave a note in
  `R CMD check`. The function is now `.PreambleCombined()`;
  `.PreambleBiblatexCombined()` stays as an alias for documents that
  still call it. `make project` deletes the old file; delete it in
  Overleaf too.

## rProject 0.0.62

### Patch

- The pkgdown template (`inst/pkgdown/_pkgdown.yml`) renders math with
  KaTeX (`math-rendering: katex`) instead of MathJax. pkgdown 2.2.1
  writes its MathJax configuration after the MathJax script, which
  replaces the running MathJax object, so macros MathJax autoloads, such
  as `\boldsymbol`, failed on every site using the template
  (simStateSpace, the cran-beta\* packages).

## rProject 0.0.61

### Patch

- The Posit Package Manager snapshot is the day before the image’s date
  (`.SnapshotDate()`), in the lock (`snapshot`) and in
  [`PkgRepo()`](https://ijapesigan.github.io/rProject/reference/PkgRepo.md).
  The lock took the image’s own date (UTC), and a day’s snapshot is
  published only after that day ends: docs.sif built on 2026-11-01 (EDT)
  was dated 2026-11-02, the cran-beta\* locks said
  `snapshot <- "2026-11-02"`, and every CI job that installs from the
  snapshot failed. At build time the image installs the newest packages,
  which is the previous day’s snapshot.
- `image-lock.sh` (CI) checks that the lock’s snapshot is published and
  otherwise uses the newest earlier one (up to a week back), with a
  warning, so locks from before 0.0.61 work too.

## rProject 0.0.60

### Minor

- rProject is a pkgdown template package: `inst/pkgdown/_pkgdown.yml`
  holds the shared site look (Bootstrap 5, `math-rendering: mathjax`,
  Roboto, Roboto Slab, and Roboto Mono, and the Penn State colors
  Nittany Navy, Beaver Blue, Pugh Blue, and Coaly). A project’s
  `.setup/pkgdown/_pkgdown.yml` sets `template: package: rProject` in
  place of its own `template:` block; its own settings still win.
  rProject’s site uses it, and its `url` is the GitHub Pages site.
- The Quarto `custom.scss` (the `lib`, `man`, and `talk` sets, and
  rProject’s own) uses the same fonts and colors, including the book
  sidebar. The Fira Sans and Fira Code imports are gone (Fira Code came
  from cdn.rawgit.com, which is shut down). Projects get it at their
  next `make project`.

### Patch

- [`PkgRepo()`](https://ijapesigan.github.io/rProject/reference/PkgRepo.md)
  and the template `make-project.R` use Posit Package Manager’s `cran`
  repository (`https://packagemanager.posit.co/cran/`). The `all`
  repository (CRAN and Bioconductor) no longer serves date snapshots:
  `/all/2026-10-31/` returned 404, so `R CMD check` could not read
  `PACKAGES` and packages the image lacks could not be installed from
  the snapshot. Bioconductor packages still come through `BiocManager`.

## rProject 0.0.59

### Patch

- [`Dependencies()`](https://ijapesigan.github.io/rProject/reference/Dependencies.md)
  and the template `make-install.R` copy `.setup/r-dependencies/` into
  `R/` with `overwrite = TRUE`, and `make-install.R` copies
  `.setup/cpp/Makevars` and `Makevars.win` into `src/` the same way.
  Before, [`file.copy()`](https://rdrr.io/r/base/files.html) kept the
  copy already in `R/` (or `src/`), so an updated helper never reached
  the build: metaDyn ran stale `mxHelper-run-dot.R` and
  `mxHelper-ensure-good-hessian-dot.R`.

## rProject 0.0.58

### Minor

- docker set: the README’s “Use” part starts with RStudio Server when
  the `Dockerfile` publishes port 8787 or installs RStudio
  (`install_rstudio.sh`):
  `docker run --rm -ti -e PASSWORD=yourpassword -p 127.0.0.1:8787:8787 <image>`,
  the address `http://localhost:8787`, the username (`DEFAULT_USER`,
  else `rstudio`), and the password, as docker-docs’ and docker-rocker’s
  READMEs had before the template.
- [`SecretScan()`](https://ijapesigan.github.io/rProject/reference/SecretScan.md):
  the OpenAI and Anthropic key patterns need a left boundary (no letter,
  digit, `_`, or `-` before `sk-`), so `sk-` inside a longer name is not
  a key. Simulation run folders such as
  `task-1-rep-1-alternative-200-...` matched from `ta[sk-1-...]`:
  manMetaVARMed’s push 09bbf46 failed
  [`Verify()`](https://ijapesigan.github.io/rProject/reference/Verify.md)
  on 14 such false positives.
- Makefiles (package, lib, talk, docker): a project without
  `.setup/scripts/make-project.R` downloads the current one from
  rProject on GitHub before anything else (it installs the newest
  rProject), and falls back to the image’s
  [`Template()`](https://ijapesigan.github.io/rProject/reference/Template.md)
  only when offline. Before, the image’s rProject wrote the template
  files, so an image older than a workflow stopped `make project`
  (“Unknown workflows”: docker-torch and docker-rarch with docs built
  before the amd64-only workflows).
- docker set: the README names the image from
  `.setup/repo/public-github.md` locally and from `GITHUB_REPOSITORY` in
  GitHub Actions, and stops when it has neither. Make Project renders
  the README in the public repository, where `.setup/repo/` (private) is
  absent, so docker-r2u’s README read `NA/NA` and its badges pointed to
  `github.com/NA`. `rproject_sys.sh` installs `libfreetype-dev` (Ubuntu
  24.04 and 26.04; 26.04 has no `libfreetype6-dev`).
- cran set: `check-oldrel.yml`, `check-standard.yml`,
  `non-ascii-check.yml`, `rhub-cran-add-03.yml`, and
  `rhub-cran-add-04.yml` move from the rproject set to the cran set, so
  every cran project gets the 19 workflows the cran-\* repositories run
  (rProject keeps them through the cran set). With `type <- "cran"` in
  `project.R`, a cran project can delete its workflows in Overleaf:
  `make project` writes them.
- docker set: system dependencies are installed with an `apt_install()`
  function (skips packages already installed; updates the apt lists only
  when they are empty), and R packages with
  `install2.r --error --skipinstalled -n -1`. `install-cran.sh` and
  `install-github.sh` look up the system dependencies of the listed
  packages and of their R dependencies with
  [`pak::pkg_sysreqs()`](https://pak.r-lib.org/reference/pkg_sysreqs.html)
  (the r-hub system requirements database) before installing, so a
  rocker-based image (PPM binaries without system libraries) gets them
  without hand-written `*_sys.sh` lists; `install-github.sh` installs
  the CRAN dependencies from each DESCRIPTION
  ([`pak::pkg_deps()`](https://pak.r-lib.org/reference/pkg_deps.html))
  with `install2.r`, then the packages without dependencies.
  `install-apt.sh` uses `apt_install()`.
- `build-docs.sh` (“build docs”) runs `make project` (and `make readme`)
  in each project before it publishes, so the files make writes
  (workflows, `Makefile`, scripts, `README.md`) are in the push; a push
  that would delete a workflow stops the run, and a dry run prints the
  whole change. Before, it would have published docker-docs without its
  workflows.
- `clone.sh` (`make auto`) clones through the SSH alias `github-<owner>`
  when `~/.ssh/config` defines it (as on Roar), else `github.com`.
- The template files pass lint in rProject: `lint_dir()` skips hidden
  folders, so they were first linted when 0.0.54 moved them to
  `inst/template/` (Lint R Package had failed since 2026-10-21).
  `detritus.R` and the knitr option scripts drop
  [`return()`](https://rdrr.io/r/base/function.html);
  `KnitrOptionsDefault()` takes
  [`Detritus()`](https://ijapesigan.github.io/rProject/reference/Detritus.md)
  from [`source()`](https://rdrr.io/r/base/source.html)’s value;
  `load.R`’s comments are prose. `make lint` and the lint workflow skip
  only `indentation_linter` on `.Rtex` files: lintr counts the `%` of a
  chunk-option line (`% #| label = ...`) as indentation (the manuscripts
  had the same false positive).
- Template sets: docker gains `make-install.R`, `make-packages.R`, and
  `.setup/scripts/.gitignore` (its Makefile uses them); talk gains
  `make-config.R` and `verify.sh` (`make verify`). So in every type,
  `.setup/scripts/` holds `project.R` plus generated files. In Overleaf,
  a project keeps only the files it needs to compile and to run `make`:
  the compile files (tier 1), `latexmkrc`, the `Makefile` (the entry
  point), the `.gitignore` files (a fresh clone keeps its export rules),
  and `project.Rproj` (knitr finds the root by it), all as regular
  files, uploaded when the template changes (the agent names the
  affected projects); everything else `make` writes is removed from
  Overleaf. The only links are `.setup/r-dependencies/*` (the functions
  project) and `bib.bib` (`inst/template/README.md`, “Overleaf”).
  [`Template()`](https://ijapesigan.github.io/rProject/reference/Template.md)
  writes the tier 1 files too and names the kept files it writes for
  upload (no more “Links to refresh”);
  [`Verify()`](https://ijapesigan.github.io/rProject/reference/Verify.md)
  compares the `Makefile` and the `.gitignore` files with the private
  repository.
- `build-docs.sh` writes the template files first
  ([`Template()`](https://ijapesigan.github.io/rProject/reference/Template.md))
  when a download has no `Makefile` or `make-project.R`.
- docker set: the install scripts are generic and read the project’s
  lists. `scripts/install-apt.sh` (`apt.txt`), `install-cran.sh`
  (`cran.txt`, one `install2.r` call), `install-github.sh`
  (`github.txt`, one `install_github()` call after CRAN; stops without
  `GITHUB_PAT`, as the anonymous GitHub limit of 60 calls an hour had
  broken docker-r2u’s daily build since 2026-10-20), and `check.sh`
  (loads every listed package and fails naming each one that does not
  load). The lists name only the packages wanted, never their
  dependencies: those change upstream, and `install2.r` (bspm binaries
  on r2u, PPM elsewhere) and each DESCRIPTION resolve them at every
  build. Each script does nothing without its list.
- docker set: `.setup/readme/README.Rmd` is a template file. The README
  shows the image, a badge for each workflow the project runs, the
  project’s own paragraph (`.setup/readme/description.md`), how to run
  the image with Docker and Apptainer (`apptainer pull docker://`), the
  packages in `cran.txt` and `github.txt`, and each workflow with its
  trigger, all read when `make readme` runs.
- `workflow_next` may name several images (`c("owner/a", "owner/b")`):
  the daily build starts each one (docker-dev starts docker-docs and
  docker-rocker).
- Workflow catalog: `docker-build-push-amd64-only` and
  `docker-build-push-daily-amd64-only`, for images with x86-only parts
  (docker-torch: CUDA).
- “build lib” (`.setup/scripts/build-lib.sh`): publishes every lib-\* in
  [`BibLib()`](https://ijapesigan.github.io/rProject/reference/BibLib.md)
  (`make all` on a compute node, then `make auto`’s steps and the tag),
  waits for their CI, then dispatches rProject’s Make Project
  (`bib.bib`, `quarto.bib` on `main`) and Compile LaTeX (rProject Daily)
  (the `latex` branch) and checks that each bibliography has every entry
  of the public lib-\*. `--bib-only` (“build lib only”) rebuilds the
  bibliographies alone.
- Keyword “start” (global instructions): a fresh session reads the
  handoff and `todo.txt`, checks what is pending (a push it waits for is
  verified and recorded as for “O2G”), reports, and waits. Not `/init`,
  Claude Code’s own command.
- [`BibLib()`](https://ijapesigan.github.io/rProject/reference/BibLib.md)
  stops when some lib-\* cannot be cloned (a `bib.bib` without them
  would look complete); when none can (offline),
  [`Bib()`](https://ijapesigan.github.io/rProject/reference/Bib.md)
  still keeps the previous `bib.bib`.
- [`LatexCompile()`](https://ijapesigan.github.io/rProject/reference/LatexCompile.md)
  (`make latex`) checks each log: a document whose last run failed
  (fatal error, TeX capacity exceeded) stops the build in GitHub Actions
  and gives a warning locally. `latexmk -f` had left lib-apa as a
  one-page stub for two days while CI reported success.

## rProject 0.0.57

### Minor

- Our own lock, not renv.
  [`Lock()`](https://ijapesigan.github.io/rProject/reference/Lock.md)
  (`make auto`) also records the image (`image`, a registry digest read
  from the running sif’s labels, and `image_name`), the Posit Package
  Manager snapshot (`snapshot`, the image’s date), `r_version`, and the
  packages the project adds (`extra_cran`, `extra_github`). For a
  proprietary add-on sif it records the sif’s name, source, checksum
  (`sif_sha256`), and date; CI runs the public image. docker-\* projects
  get no lock.
- `make project` restores the lock by default, locally and in GitHub
  Actions (was: CI only, or `LOCK=TRUE`); `make upgrade` (new; or
  `make project LOCK=FALSE`) follows the newest rProject, and the next
  `make auto` updates the lock. `make project` says when a newer
  rProject exists or when the running sif is not the locked image,
  checks that the image provides rProject’s imports before installing
  it, and names packages in `.library` that hide the image’s. docker-\*
  always follow the newest rProject.
- No upgrades anywhere: a package found in any library is never
  upgraded.
  [`PkgProjectGitHub()`](https://ijapesigan.github.io/rProject/reference/PkgProjectGitHub.md)
  reinstalls only for a commit SHA that differs from the installed one
  (a branch or tag never does) and uses
  `remotes::install_github(upgrade = "never")`;
  [`PkgDevelGitHub()`](https://ijapesigan.github.io/rProject/reference/PkgDevelGitHub.md)
  installs only missing packages;
  [`Build()`](https://ijapesigan.github.io/rProject/reference/Build.md),
  `make install`, and every
  [`pak::pkg_install()`](https://pak.r-lib.org/reference/pkg_install.html)
  pass `upgrade = FALSE`.
- [`PkgRepo()`](https://ijapesigan.github.io/rProject/reference/PkgRepo.md)
  uses the snapshot of the image’s date (`RPROJECT_SNAPSHOT`, the
  running sif, the lock, or `latest`) and knows Ubuntu noble.
- GitHub Actions: each workflow that runs the image starts with a job,
  `image` (`.setup/scripts/image-lock.sh`), that reads the lock; the
  main job runs that image. A scheduled run, a manual run with the new
  input `latest`, no lock, or a digest gone from the registry runs the
  latest image. The setup-r workflows (check-full, check-standard,
  check-oldrel, test-coverage, lint) and the r-hub workflows install
  packages from the snapshot (not on R-devel); check-full’s `release`
  rows run the lock’s R version.
- [`CleanPkg()`](https://ijapesigan.github.io/rProject/reference/CleanPkg.md)
  (`make cleanpkg`) removes the project’s `.library` only; it no longer
  uninstalls the image’s packages. `make-all.yml` no longer runs it, and
  `make-project.R` installs rProject without its dependencies in GitHub
  Actions too.
- Convention for images with proprietary software: the public image
  `ijapesigan/<name>` never holds it; an add-on is built locally from
  `<name>.sif` with `Bootstrap: localimage` into `<name>-plus.sif` and
  never pushed (template `inst/plus/plus.def`).
- In rProject itself, `make project` documents and installs the working
  copy into `.library` (rProject builds itself from source; its GitHub
  HEAD is the last release).
- `make-project.R` is one file for every type (the `common` set; the
  docker set keeps an identical copy); talk gets the template `Makefile`
  (the same as the package one).
  [`Template()`](https://ijapesigan.github.io/rProject/reference/Template.md)
  says to delete an Overleaf link when it overwrites a linked file.
- Nine unused docker workflows leave the catalog (`removed.tsv`).
- [`Verify()`](https://ijapesigan.github.io/rProject/reference/Verify.md)
  compares hand-written vignettes; only those knitted from
  `.setup/vignettes/` are skipped.
  [`Verify()`](https://ijapesigan.github.io/rProject/reference/Verify.md)
  takes the log named in the commit message (`Log:`) first, then the
  newest pending log (two logs may be pending, e.g. a deletions-only
  push first).
- [`LatexCompile()`](https://ijapesigan.github.io/rProject/reference/LatexCompile.md)
  gives pdfTeX 10 million more words of main memory (`extra_mem_bot`):
  `lib-apa` (biblatex-apa over the whole library) ran out of memory with
  biblatex 3.22 and compiled to a one-page stub.
- Vignette “How an rProject Project Works”: section “Reproducible
  builds”.

## rProject 0.0.56

### Minor

- [`Tags()`](https://ijapesigan.github.io/rProject/reference/Tags.md)
  (new) lists the key, annotation, and keywords of `quarto.bib` with
  rProject’s own parser; the “Library Tags” page (`tags.qmd`, lib, man,
  talk) uses it. `RefManageR` is dropped from
  [`PkgDevel()`](https://ijapesigan.github.io/rProject/reference/PkgDevel.md)
  and the docker image.
- Overleaf keeps only the files its PDF compile needs (LaTeX preamble,
  `r-scripts`, `load.R` (now a link), style files, lib documents,
  `latexmkrc`). `Makefile` and `.setup/latex/.gitignore` are now written
  by make; so are the lib `.gitignore` and `_quarto.yml`, and every
  `clone.sh`. A fresh copy from Overleaf runs
  `Rscript -e 'rProject::Template(getwd())'` once.
- Placeholders `{{project}}`, `{{public}}`, `{{owner}}`, `{{repo}}` in
  any tier 2 template file; a file that needs the public repository is
  skipped without one.
- [`Lock()`](https://ijapesigan.github.io/rProject/reference/Lock.md)
  (new): `make auto` writes `.setup/scripts/rproject.lock` (the rProject
  commit and version); `make project` installs that rProject in GitHub
  Actions and locally with `make project LOCK=TRUE`. `rproject_ver` is
  removed. `make auto` also tags `v<Version>` once per version.

## rProject 0.0.55

### Minor

- The daily docker builds run as a chain instead of on staggered crons.
  The template `docker-build-push-daily-multi.yml` always listens for a
  `base-image-built` event (`repository_dispatch`) and
  `workflow_dispatch`; it has a schedule only when `workflow_cron` is
  set in `project.R`, and, when `workflow_next` (`"owner/repository"`)
  is set, a last step that sends the event to the next image after a
  successful build (with the `PAT` secret). So each image builds right
  after its base, and a failure stops the chain. `workflow_cron` is now
  optional; an invalid `workflow_next` stops
  [`Template()`](https://ijapesigan.github.io/rProject/reference/Template.md).
- `.TemplateFill()`: a value may span several lines, and a line that
  holds only an empty placeholder is dropped.

## rProject 0.0.54

### Minor

- One template source: every workflow now lives in `inst/template/`.
  rProject’s own workflows come from a new set, `rproject`
  (`.TemplateSets()$rProject` is `common package cran rproject`), so
  `make` writes rProject’s `.github/workflows/` too. `.setup/docker/`
  (with `archive/`) and `.setup/lib/` are gone.
- Workflow catalog (`inst/template/workflows/`): workflows that only
  some projects run (docker builds, `make-topics`). A project names them
  in `project.R` (`workflows <- c(...)`). The daily docker build is one
  template, `docker-build-push-daily-multi.yml`, written as
  `docker-build-push-daily-multi-<workflow_daily>.yml` with `{{title}}`
  and `{{cron}}` filled from `workflow_title` and `workflow_cron`. Only
  these keys are filled; other braces (e.g. `{{version}}`) are kept. An
  unknown workflow name stops with the list of valid ones.
  `docker-build-push-multi` moves from the `docker` set to the catalog.
  `docker-build-push-daily-docs.yml` (unused) is dropped.
- Shared workflows are the same for every type: `lint`,
  `pkgdown-gh-pages`, and `source` move from `cran` to `package` (cran,
  man, rProject); man and talk get the current versions (man’s
  `make.yml` without `make bibrproject`).
- Standard folders (`inst/template/folders.tsv`): each folder, its
  types, whether it is private, who writes and reads it, and its
  purpose.
  [`Template()`](https://ijapesigan.github.io/rProject/reference/Template.md)
  creates the folder skeleton of the type (an empty `.gitignore` in each
  folder marked `create`; an existing `.gitignore` is kept).
- Removed files (`inst/template/removed.tsv`):
  [`Template()`](https://ijapesigan.github.io/rProject/reference/Template.md)
  deletes files that left the template and names them (to delete in
  Overleaf too); a folder is deleted only when nothing but `.gitignore`
  files is left in it, and nothing in a private folder is touched.
  0.0.54 removes `.devcontainer/`, `.setup/cran/`, `.setup/coverage/`,
  `.setup/latex/apa7/`, `.setup/scripts/secrets.R`, and an empty
  `.setup/bin/`.
  [`Template()`](https://ijapesigan.github.io/rProject/reference/Template.md)
  returns the deleted files in the attribute `removed`.
- [`Tree()`](https://ijapesigan.github.io/rProject/reference/Tree.md)
  (new; `make tree`): the project’s folders and what each is for; flags
  missing standard folders, and folders that are not standard for the
  type.
- [`AI()`](https://ijapesigan.github.io/rProject/reference/AI.md): the
  AGENTS.md folder map comes from `folders.tsv` for the project’s type;
  `make tree` is in the make targets; the container section says
  [`Template()`](https://ijapesigan.github.io/rProject/reference/Template.md)
  writes the workflows.
- New vignette, “How an rProject Project Works”: types, folders,
  template tiers, the Overleaf protocol, make targets, and keywords.
- `.VerifyPublic()` (so `make auto` and
  [`Verify()`](https://ijapesigan.github.io/rProject/reference/Verify.md))
  reads the private folders from `folders.tsv`; `.setup/notes/` and
  `.setup/repo/` are added to the template `.gitignore`.
- `.setup/latex/pdf/` is left out of the public export (cran
  `.gitignore`); the CI builds it.
- [`Coverage()`](https://ijapesigan.github.io/rProject/reference/Coverage.md)
  no longer copies `.setup/coverage/.covrignore`, and
  `test-coverage.yml` drops its `.covignore` step (a typo; it never
  ran). Put covr’s `.covrignore` at the project root.
- [`Binary()`](https://ijapesigan.github.io/rProject/reference/Binary.md)
  stays: `.setup/bin/` is an optional folder for R scripts run at
  `make project` (for example, to build a bespoke binary); `make` no
  longer creates it.

## rProject 0.0.53

### Minor

- [`Template()`](https://ijapesigan.github.io/rProject/reference/Template.md)
  (new; `make template`, and `make project` runs it) writes the template
  files of the project’s type from rProject’s `inst/template/`, so a
  template change reaches a project with `make` and no Overleaf refresh.
  The type is a new line in `.setup/scripts/project.R`
  (`type <- "cran"`; one of `"rProject"`, `"cran"`, `"man"`, `"lib"`,
  `"talk"`, `"docker"`). Tier 2 files (workflows, scripts, …) are
  written when missing or different, and an overwritten file is named.
  Tier 1 files (`Makefile`, `latexmkrc`, the LaTeX preamble, …) stay
  Overleaf links:
  [`Template()`](https://ijapesigan.github.io/rProject/reference/Template.md)
  lists the ones that differ as links to refresh. `check = TRUE` writes
  nothing. Nothing is written in GitHub Actions.
  `inst/template/manifest.tsv` lists the files;
  `inst/template/README.md` explains the layout and the sources. The
  apa7 class is not a template: manuscripts use the copy in the TeX
  distribution (CTAN), and the man projects drop their
  `.setup/latex/apa7/` during the rollout.
- `make project` writes the template files first when
  `.setup/scripts/make-project.R` is missing (a fresh copy from
  Overleaf), using the image’s rProject.
- [`Verify()`](https://ijapesigan.github.io/rProject/reference/Verify.md)
  skips the tier 2 template files of the project’s type: they are
  written by make and are not uploaded.
- [`AI()`](https://ijapesigan.github.io/rProject/reference/AI.md) reads
  the project type from the `type` line in `project.R` when it is
  present.
- [`AIGlobal()`](https://ijapesigan.github.io/rProject/reference/AIGlobal.md)
  merges `claude-settings.json` into an existing
  `~/.claude/settings.json`: its keys win, permission rules are added to
  the existing ones, and other keys (e.g., an MCP allow, `autoMode`) are
  kept. Before, it replaced the file.
- Docker, lib, and manuscript templates now live in rProject
  (`inst/template/docker`, `lib`, `man`).
- rProject’s `make bib` (so `make all`) rebuilds `bib.bib` from the
  public `lib-*` repositories (`Bib(bib_lib = TRUE)`; the Makefile
  checks `type <- "rProject"` in `project.R`); other projects are
  unchanged. If no repository can be cloned (e.g., offline), the
  previous `bib.bib` is kept, with a warning.

### Patch

- [`BibLib()`](https://ijapesigan.github.io/rProject/reference/BibLib.md)
  clones without the user’s git config (`GIT_CONFIG_GLOBAL=/dev/null`; a
  config that rewrites https to ssh made the clones hang in the
  container), never prompts, clones shallow and quietly, and copies only
  the `lib-*.bib` entries (before, a clone’s own `quarto.bib` was left
  in `.setup/latex/bib/`). The `bib` target sets the same git
  environment, so it also works with an older installed rProject.

## rProject 0.0.52

### Patch

- `.github/workflows/check-full.yml`: the R-CMD-check-full matrix drops
  `windows-latest (3.6)` (below the minimum R of the template’s
  packages) and `windows-latest (oldrel-4)` (r-lib/actions dropped it
  too; RcppArmadillo code fails to link there), adds
  `windows-latest (oldrel-1)` (CRAN’s r-oldrel-windows flavor), and
  replaces `ubuntu-22.04-arm` with `ubuntu-26.04-arm` (devel and
  release). The job sets `PKG_INCLUDE_LINKINGTO: true`, so pak builds
  packages such as glmnet from source with their `LinkingTo`
  dependencies. `use-public-rspm: true` is removed; it is the default in
  `r-lib/actions/setup-r@v2`.

## rProject 0.0.51

### Minor

- `.setup/scripts/build-docs.sh` runs detached (`setsid nohup`, so it
  survives an SSH disconnect or the end of the agent’s session) and
  writes a status file next to its log (`running <pid> <host> <start>`,
  then `done` or `STOPPED: <reason>`, also when it is killed). It
  refuses to start while another run is running. `--images-only` builds
  `docs.sif` and `docs-plus.sif` alone, without a push. It checks
  rProject in both images with `Rscript --vanilla` from `/` (a project
  `.Rprofile` could hide it) and stops before the rename on a version
  mismatch.
- Global instructions: “build docs” and “build docs only” start the
  script detached and watch its status file; a new keyword, “build sif”
  (`--images-only`).
- `.setup/scripts/o2g-watch.sh` (rProject only, run on the host): after
  an upload folder, the agent watches the private repository
  (`git ls-remote` every 60 seconds, up to 8 hours) and verifies and
  records the push when a commit with the expected first line lands,
  without the user’s “O2G” (global instructions).

### Patch

- [`Verify()`](https://ijapesigan.github.io/rProject/reference/Verify.md)
  reads only the file list of the pushed commit: the log section with a
  code block that starts with the commit’s first line (the top-level
  lists for the log’s own commit message; the lists inside a later
  push’s `##` section, none for a push of records only). Before, it read
  every list in the log, so a later push in the same log failed “Listed
  files” on files of an earlier list that had changed since. If no block
  matches, every list is used, as before.

## rProject 0.0.50

### Minor

- `.setup/scripts/build-docs.sh` (rProject only, run on the host):
  “build docs” publishes the docker images in the order of
  `.setup/scripts/build-docs.txt` (the steps of `make auto` in a fresh
  download of each private repository; it waits for Make Project and
  “Docker Build and Push \[multi\]” before the next, retries failed
  multi jobs once, and stops at the first failure), then builds
  `docs.sif` and `docs-plus.sif` with docker-docs’ `run-def.sh` on one
  core into a staging folder and replaces an image only if it is not in
  use. `--only docker-docs` is “build docs only”; `DRY_RUN=1` pushes
  nothing. It first checks that the public rProject has the version in
  `DESCRIPTION`.
- Global instructions: the “build docs” and “build docs only” keywords.

## rProject 0.0.49

### Minor

- [`AI()`](https://ijapesigan.github.io/rProject/reference/AI.md)
  creates `.setup/todo/` (`todo.txt`, the user’s to-do list, and a
  `.gitignore` that keeps the folder private) if and only if the folder
  does not exist, and the project’s `AGENTS.md` lists it in the folder
  map. Agents read `todo.txt` when planning and never edit it (global
  instructions).
- [`Public()`](https://ijapesigan.github.io/rProject/reference/Public.md)
  and
  [`Verify()`](https://ijapesigan.github.io/rProject/reference/Verify.md)
  treat `.setup/todo/` as private: the public export fails if it is
  published.
  [`Verify()`](https://ijapesigan.github.io/rProject/reference/Verify.md)
  does not count changes under `.setup/todo/` as unlisted (the user
  edits the list on Overleaf at any time).
- Global instructions (`.setup/ai/global/AGENTS.md`): how agents use
  `.setup/todo/todo.txt`; `.setup/todo/` among the private folders. The
  root `.gitignore` lists `.setup/todo/`.

## rProject 0.0.48

### Patch

- [`LibFormat()`](https://ijapesigan.github.io/rProject/reference/LibFormat.md)
  keeps entry types it does not list (a type outside its list became
  `@NA`) and knows `@Collection`.
  [`LibCheck()`](https://ijapesigan.github.io/rProject/reference/LibCheck.md)
  accepts `@Collection` (an edited volume; requires `editor`, `date`,
  `title`, `publisher`) in book libraries.
- [`Bib()`](https://ijapesigan.github.io/rProject/reference/Bib.md):
  without source `.bib` files, the existing `.setup/latex/bib/bib.bib`
  is copied to `vignettes/vignettes.bib` and
  `.setup/quarto/bib/quarto.bib`. A clone of the private repository has
  only `bib.bib` (`vignettes.bib` is gitignored), so
  [`Site()`](https://ijapesigan.github.io/rProject/reference/Site.md)
  could not rebuild `vignettes.bib` and pkgdown failed with “File
  ‘vignettes.bib’ not found”.

## rProject 0.0.47

### Patch

- [`BuildIgnore()`](https://ijapesigan.github.io/rProject/reference/BuildIgnore.md):
  `.Rbuildignore` ignores the root `latexmkrc` (Overleaf’s copy, kept in
  every Overleaf project). Built from an Overleaf clone, `R CMD check`
  noted “Non-standard file/directory found at top level: ‘latexmkrc’”.
  The package copy, `inst/latexmk/latexmkrc`, is still shipped.

## rProject 0.0.46

### Minor

- [`AI()`](https://ijapesigan.github.io/rProject/reference/AI.md): a new
  project type, `"cran"`, for `cran-*` folders (R packages on CRAN or
  headed there; their `project.R` names the package). They get the
  package and the new CRAN section (`R CMD check --as-cran` clean,
  version and NEWS for every change,
  [`tempdir()`](https://rdrr.io/r/base/tempfile.html) only, the user
  submits).
- [`AI()`](https://ijapesigan.github.io/rProject/reference/AI.md): a
  project is a simulation when `.sim/README.md` (which describes the
  simulation) exists; `.sim/` alone (the template’s `make.sh`) is not
  one. rProject and plain packages were labelled “simulation”.
- [`Verify()`](https://ijapesigan.github.io/rProject/reference/Verify.md):
  `.setup/notes/claude.txt` (the resume commands, which the agent keeps
  current when the user leaves) is not counted as an unlisted change.
- `make-project.R` (linked into every project): installs rProject alone
  into `.library`, with the dependencies from the image; in GitHub
  Actions, with its dependencies.

## rProject 0.0.45

### Patch

- `.LibLatex()` (used by
  [`LibAdd()`](https://ijapesigan.github.io/rProject/reference/LibAdd.md))
  keeps its character map as a two-column matrix instead of a named
  vector. Names become symbols, which R without a UTF-8 locale (R 3.6
  and R 4.1 on Windows) could not translate: `R CMD check` warned, and
  the accents were left unconverted.

## rProject 0.0.44

### Patch

- [`LibCheck()`](https://ijapesigan.github.io/rProject/reference/LibCheck.md)
  no longer reports a layout difference for an entry checked out with
  CRLF line endings (Windows);
  [`LibFormat()`](https://ijapesigan.github.io/rProject/reference/LibFormat.md)
  and
  [`LibAdd()`](https://ijapesigan.github.io/rProject/reference/LibAdd.md)
  write LF line endings on every platform. This fixes the
  `test-rProject-lib.R` failure on the Windows R CMD check jobs.

## rProject 0.0.43

### Minor

- [`Bib()`](https://ijapesigan.github.io/rProject/reference/Bib.md)
  joins the `.bib` files into `bib.bib` verbatim and no longer rewrites
  them with RefManageR (which turned `{\'e}` into `{\a'e}`, reordered
  fields, and silently dropped entries it could not read). RefManageR is
  no longer imported; `jsonlite` is (for Crossref).
- New
  [`LibCheck()`](https://ijapesigan.github.io/rProject/reference/LibCheck.md)
  (and `make libcheck`): checks a `lib-*` library’s entries (one per
  file, file name, key and `-etal` rule, year and decade, entry type,
  required fields, ASCII, unescaped `%`, keys and DOIs used twice across
  repositories, lone suffixes, biber’s datamodel, house layout).
  `make lint` runs it in `lib-*` projects.
- New
  [`LibFormat()`](https://ijapesigan.github.io/rProject/reference/LibFormat.md)
  (and `make libformat`): puts every entry in the house layout and field
  order, with `{\'e}` accents, `--` page ranges, and bare DOIs, without
  changing what the entries say.
- New
  [`LibAdd()`](https://ijapesigan.github.io/rProject/reference/LibAdd.md):
  drafts an entry from a DOI’s Crossref record (issue date, LaTeX
  accents, key, repository, abstract, the library’s ISSN and publisher
  for the journal) and lists what it cannot decide.
- [`AI()`](https://ijapesigan.github.io/rProject/reference/AI.md): the
  library section states the conventions; the manuscript section says to
  check citations against the `lib-*` library and to add missing
  references there first.

## rProject 0.0.42

### Minor

- `.setup/repo/` records where a project lives: `private-github.md`,
  `private-overleaf.md` (the project URL, never a share link), and
  `public-github.md` (`owner/repo`, or `none`).
  [`Project()`](https://ijapesigan.github.io/rProject/reference/Project.md)
  creates it when it is missing, with the two GitHub repositories filled
  in.
- `verify.sh` clones the private repository named in
  `.setup/repo/private-github.md` (needed when `project.R` and the
  repository name differ, as in the docker projects).
- [`Verify()`](https://ijapesigan.github.io/rProject/reference/Verify.md)
  checks `.setup/repo/` (“Repo info”): an Overleaf share link fails; a
  missing file, or a repository that differs from the `.verify` remote
  or from `clone.sh`, warns.
- `Verify(record = TRUE)` records a fix-up push without a pending row:
  it finds the log from the commit message (`Log: .setup/logs/<log>`)
  and adds rows to the log and to `index.md`.
- [`AI()`](https://ijapesigan.github.io/rProject/reference/AI.md) writes
  the three locations into `AGENTS.md`, and has a `"container"` type for
  `docker-*` projects (`inst/ai/section-container.md`).
- [`Public()`](https://ijapesigan.github.io/rProject/reference/Public.md)
  and
  [`Verify()`](https://ijapesigan.github.io/rProject/reference/Verify.md)
  treat `.setup/repo/` as private, and
  [`Public()`](https://ijapesigan.github.io/rProject/reference/Public.md)
  applies `.gitignore` outside a git repository (for example, a folder
  downloaded from Overleaf).
- [`Log()`](https://ijapesigan.github.io/rProject/reference/Log.md)
  lists the files to delete in Overleaf (in the private repository but
  not in the project), and names the
  [`AI()`](https://ijapesigan.github.io/rProject/reference/AI.md) files
  as generated.

### Patch

- [`Lint()`](https://ijapesigan.github.io/rProject/reference/Lint.md)
  and
  [`Style()`](https://ijapesigan.github.io/rProject/reference/Style.md)
  skip `.verify/`;
  [`Lint()`](https://ijapesigan.github.io/rProject/reference/Lint.md)
  resolves its exclusions relative to the project and no longer hides
  errors with [`try()`](https://rdrr.io/r/base/try.html).
- `.DataManifestUsedBy()` keeps the `.setup/data-analysis/` and
  `.setup/data-process/` scripts.
- `make-project.R` upgrades rProject in the rProject project too (it
  only installed it when missing, so `.library` kept an old version).

## rProject 0.0.41

### Patch

- [`CFF()`](https://ijapesigan.github.io/rProject/reference/CFF.md)
  works from any working directory: it passes cffr the project’s
  `DESCRIPTION` file and writes `CITATION.cff` into the project folder.

## rProject 0.0.40

### Patch

- Paths and shell calls work across platforms, and with spaces in paths:
  - [`Profile()`](https://ijapesigan.github.io/rProject/reference/Profile.md)
    writes the library path with
    [`deparse()`](https://rdrr.io/r/base/deparse.html), and
    [`Environment()`](https://ijapesigan.github.io/rProject/reference/Environment.md)
    writes paths with forward slashes.
  - [`DataManifest()`](https://ijapesigan.github.io/rProject/reference/DataManifest.md)
    makes paths relative by prefix, not by a regular expression built
    from the path.
  - Shell commands go through
    [`system2()`](https://rdrr.io/r/base/system2.html), with each path
    quoted for the platform’s shell:
    [`LatexCompile()`](https://ijapesigan.github.io/rProject/reference/LatexCompile.md)
    and
    [`LatexTikzCompile()`](https://ijapesigan.github.io/rProject/reference/LatexTikzCompile.md)
    pass the `.tex` files to latexmk explicitly (no shell glob);
    [`Style()`](https://ijapesigan.github.io/rProject/reference/Style.md)
    finds the C++ files in R (no `find`);
    [`BibLib()`](https://ijapesigan.github.io/rProject/reference/BibLib.md)
    clones into the bib folder without changing the working directory;
    plus
    [`Manual()`](https://ijapesigan.github.io/rProject/reference/Manual.md),
    [`InstallLocal()`](https://ijapesigan.github.io/rProject/reference/InstallLocal.md),
    [`ConfigFiles()`](https://ijapesigan.github.io/rProject/reference/ConfigFiles.md)
    (`make -C`),
    [`Public()`](https://ijapesigan.github.io/rProject/reference/Public.md),
    and
    [`Verify()`](https://ijapesigan.github.io/rProject/reference/Verify.md).
  - New internal helpers: `.PathSlash()` and `.ShellQuote()`.
- Tests pass on the plain GitHub runners (ubuntu, macOS, Windows) and
  under covr. Tests of functions that need the container layout
  ([`Lint()`](https://ijapesigan.github.io/rProject/reference/Lint.md),
  [`Style()`](https://ijapesigan.github.io/rProject/reference/Style.md),
  [`PkgProjectVersion()`](https://ijapesigan.github.io/rProject/reference/PkgProjectVersion.md))
  skip when their packages are not in the site library. Tests of
  Unix-only behavior (file modes, `clang-format`,
  [`CleanPkg()`](https://ijapesigan.github.io/rProject/reference/CleanPkg.md))
  skip on Windows, as do
  [`Public()`](https://ijapesigan.github.io/rProject/reference/Public.md)
  and
  [`Verify()`](https://ijapesigan.github.io/rProject/reference/Verify.md)
  until a Windows run confirms them. Tests now use paths with spaces.
- `inst/shell/install-*.sh`: a ShellCheck directive for the sourced
  `install-common.sh` (SC1091).

## rProject 0.0.39

### Patch

- Unit tests for every exported function. Slow tests (installers,
  network, full LaTeX and Quarto builds) run only with
  `RPROJECT_SLOW_TESTS=true`. Functions that change the machine
  ([`TinyTex()`](https://ijapesigan.github.io/rProject/reference/TinyTex.md),
  [`CleanTinyTex()`](https://ijapesigan.github.io/rProject/reference/CleanTinyTex.md),
  [`PkgDevel()`](https://ijapesigan.github.io/rProject/reference/PkgDevel.md),
  [`PkgDevelGitHub()`](https://ijapesigan.github.io/rProject/reference/PkgDevelGitHub.md))
  are checked for their interface only.
  [`CleanPkg()`](https://ijapesigan.github.io/rProject/reference/CleanPkg.md)
  is tested in a separate R process whose library paths are temporary.
- [`CleanProj()`](https://ijapesigan.github.io/rProject/reference/CleanProj.md)
  keeps `.sim` and `.sif` unless `sim = TRUE` or `sif = TRUE`, as
  documented. It used to delete them.
- The package ships `inst/latexmk/latexmkrc` again (Overleaf’s latexmk
  configuration), so
  [`LatexCompile()`](https://ijapesigan.github.io/rProject/reference/LatexCompile.md)
  and
  [`LatexTikzCompile()`](https://ijapesigan.github.io/rProject/reference/LatexTikzCompile.md)
  use the same latexmk rules on GitHub Actions and locally as on
  Overleaf. `.gitignore` now ignores only the root `latexmkrc`, and
  [`Verify()`](https://ijapesigan.github.io/rProject/reference/Verify.md)
  compares `inst/latexmk/latexmkrc`.
- The
  [`Clean()`](https://ijapesigan.github.io/rProject/reference/Clean.md)
  documentation says that `push = TRUE` does not delete `*secrets*`
  files in hidden folders such as `.setup`.

## rProject 0.0.38

### Patch

- The user chooses the Apptainer image and runs
  `apptainer exec <image>`.
  [`Log()`](https://ijapesigan.github.io/rProject/reference/Log.md)
  records the image that actually ran (its name, build date, and base
  digest, from the container’s labels) under “Make commands run”.
- The project instructions
  ([`AI()`](https://ijapesigan.github.io/rProject/reference/AI.md)) tell
  agents not to pick an image; `.setup/ai/project.md` has a line for the
  image a project usually uses.
- [`AI()`](https://ijapesigan.github.io/rProject/reference/AI.md) no
  longer takes `sif`.
- [`SizeCheck()`](https://ijapesigan.github.io/rProject/reference/SizeCheck.md)
  and
  [`Verify()`](https://ijapesigan.github.io/rProject/reference/Verify.md)
  skip `.sif/`.

## rProject 0.0.37

### Patch

- Added `inst/shell/install.sh` to install or update the machine tools
  into `~/.local` on Linux (Apptainer, Claude Code, Codex, Copilot,
  Gemini, herdr, gh): `bash install.sh machine`, or name the tools;
  `--list` shows versions. Each tool keeps its previous version if the
  new one fails.
- Added
  `inst/shell/install-{apptainer,claude,codex,copilot,gemini,herdr}.sh`
  and `install-common.sh`. `install-gh.sh` now installs the prebuilt
  release, checked against its SHA-256 checksums. `install-gemini.sh`
  links `node` into `~/.local/bin`, so Gemini works without nvm being
  loaded.

## rProject 0.0.36

### Patch

- `make verify RECORD=TRUE` (run as
  `apptainer exec <sif> make verify RECORD=TRUE`) pulls the private
  repository into `.verify` and checks the push.
  `.setup/scripts/verify.sh` only pulls (git; no R, no Apptainer).
- [`Verify()`](https://ijapesigan.github.io/rProject/reference/Verify.md)
  has a new check, “New commit”, which fails, and records nothing, when
  the commit is already in `.setup/logs/index.md` (a stale `.verify` or
  no new push).
- Makefile targets never call Apptainer; `make auto` and `make public`
  call `Rscript`.

## rProject 0.0.35

### Patch

- Data tiers: `.setup/data-raw` (shareable), `.setup/data-private`
  (restricted; never public), `.setup/data-external` (local only), and
  `.setup/data-cache` (local only).
- Added the
  [`DataPath()`](https://ijapesigan.github.io/rProject/reference/DataPath.md)
  function to find a data file by its plain name in the tiers, stored as
  is or compressed (`.xz`, `.gz`); `plain = TRUE` returns an
  uncompressed copy for tools such as Mplus.
- Added the
  [`DataCompress()`](https://ijapesigan.github.io/rProject/reference/DataCompress.md)
  function to compress data files with xz, so they do not count as
  editable text in Overleaf.
- Added the
  [`DataManifest()`](https://ijapesigan.github.io/rProject/reference/DataManifest.md)
  function and the `make manifest` target to write `.setup/ai/data.md`
  (private): tier, size, MD5, status, source, location, and the scripts
  that use each file.

## rProject 0.0.34

### Patch

- Added the
  [`AI()`](https://ijapesigan.github.io/rProject/reference/AI.md)
  function and the `make ai` target.
  [`AI()`](https://ijapesigan.github.io/rProject/reference/AI.md) writes
  the project’s AI instructions (`AGENTS.md`, `CLAUDE.md`,
  `.github/copilot-instructions.md`) from templates in `inst/ai`, and
  creates `.setup/ai/project.md` for project facts once. Project types
  are detected (package, manuscript, simulation, library, talk) or set
  with an `ai` list in `.setup/scripts/project.R`. `make project` runs
  it.
- `make project` upgrades rProject in other projects when GitHub has a
  newer commit (a pinned `rproject_ver` is still honored).
- [`Verify()`](https://ijapesigan.github.io/rProject/reference/Verify.md)
  and [`Log()`](https://ijapesigan.github.io/rProject/reference/Log.md)
  treat the generated AI instruction files as generated.

## rProject 0.0.33

### Patch

- Added the
  [`SizeCheck()`](https://ijapesigan.github.io/rProject/reference/SizeCheck.md)
  function and the `make sizecheck` target to check a project against
  Overleaf’s limits (editable text, file sizes, number of files, total
  size, duplicates). `make lint` reports it.
- Added the
  [`Public()`](https://ijapesigan.github.io/rProject/reference/Public.md)
  function and the `make public` target. `make auto` calls
  [`Public()`](https://ijapesigan.github.io/rProject/reference/Public.md)
  before `git add`, so private files, files over 50 MB, and tokens are
  never published.

## rProject 0.0.32

### Patch

- Added the
  [`Spec()`](https://ijapesigan.github.io/rProject/reference/Spec.md)
  and [`Log()`](https://ijapesigan.github.io/rProject/reference/Log.md)
  functions and the `make spec` and `make log` targets.
  [`Log()`](https://ijapesigan.github.io/rProject/reference/Log.md)
  writes the change-set log, adds a pending row to
  `.setup/logs/index.md`, and lists the files to update in Overleaf by
  comparing the project with the private repository.
- `.setup/scripts/verify.sh` keeps the clone of the private repository
  in `.verify` (local only), so `make verify` and `make log` work inside
  the container.
- [`Verify()`](https://ijapesigan.github.io/rProject/reference/Verify.md)
  ignores the generated `Config/roxygen2/version` line in `DESCRIPTION`.

## rProject 0.0.31

### Patch

- Added the
  [`Verify()`](https://ijapesigan.github.io/rProject/reference/Verify.md)
  function, the `make verify` target, and `.setup/scripts/verify.sh` to
  check an Overleaf push against its change-set log: listed files,
  deletions, unlisted changes, the commit message, secrets, and the
  public export. With `record = TRUE`, the result is written to the log
  and `.setup/logs/index.md`.

## rProject 0.0.30

### Patch

- [`BuildIgnore()`](https://ijapesigan.github.io/rProject/reference/BuildIgnore.md)
  excludes AI tool files from package builds: `.claude`, `CLAUDE.md`,
  `CLAUDE.local.md`, `.mcp.json`, `AGENTS.md`, `.codex`, `GEMINI.md`,
  and `.gemini`.

## rProject 0.0.29

### Patch

- [`AIGlobal()`](https://ijapesigan.github.io/rProject/reference/AIGlobal.md)
  installs the GitHub Copilot instructions to
  `~/.copilot/copilot-instructions.md`, which Copilot loads in every
  session. `COPILOT_CUSTOM_INSTRUCTIONS_DIRS` is no longer needed.

## rProject 0.0.28

### Patch

- [`ConfigFiles()`](https://ijapesigan.github.io/rProject/reference/ConfigFiles.md)
  no longer takes `git_user`. It clones `repo` (default
  `ijapesigan/dotfiles`) anonymously over HTTPS, ignoring Git URL
  rewrites, so `make dotfiles` works inside containers. It stops with an
  error when the clone or `make` fails.

## rProject 0.0.27

### Patch

- Added the
  [`AIGlobal()`](https://ijapesigan.github.io/rProject/reference/AIGlobal.md)
  function and the `make aiglobal` target to install global AI
  instructions for Claude Code, Codex, and GitHub Copilot.

## rProject 0.0.26

### Patch

- Secrets are read from the local machine (`$RPROJECT_SECRETS`,
  `~/.config/rproject/<project>.R`, or `~/.config/rproject/secrets.R`)
  in `.setup/scripts/make-project.R`. `.setup/scripts/secrets.R` is only
  used as a fallback, with a warning.
- [`Environment()`](https://ijapesigan.github.io/rProject/reference/Environment.md)
  sets the permissions of `.Renviron` to `600`.
- Added the
  [`SecretScan()`](https://ijapesigan.github.io/rProject/reference/SecretScan.md)
  function and the `make secretscan` target.

## rProject 0.0.25

### Patch

- Changed year from 2025 to 2026 in MIT license.

## rProject 0.0.24

### Patch

- Address
  [`remotes::install_github()`](https://remotes.r-lib.org/reference/install_github.html)
  deprecation by using
  [`pak::pkg_install()`](https://pak.r-lib.org/reference/pkg_install.html).

## rProject 0.0.23

### Patch

- Edits to the
  [`Lint()`](https://ijapesigan.github.io/rProject/reference/Lint.md)
  function.

## rProject 0.0.22

### Patch

- Added the
  [`PkgProjectBioconductor()`](https://ijapesigan.github.io/rProject/reference/PkgProjectBioconductor.md)
  function.

## rProject 0.0.21

### Patch

- Specific `rProject` GitHub commit can be installed via the
  `rproject_ver` object in `.setup/scripts/project.R`.

## rProject 0.0.20

### Patch

- Updated MIT license year to 2025.

## rProject 0.0.19

### Patch

- The
  [`PkgProjectGitHub()`](https://ijapesigan.github.io/rProject/reference/PkgProjectGitHub.md)
  function gives priority to installing packages that contain the `@`
  character in their specification.
- The
  [`PkgProjectVersion()`](https://ijapesigan.github.io/rProject/reference/PkgProjectVersion.md)
  function installs the available package first before checking its
  version.

## rProject 0.0.18

### Patch

- Added `.quarto` in the
  [`BuildIgnore()`](https://ijapesigan.github.io/rProject/reference/BuildIgnore.md)
  function.

## rProject 0.0.17

### Patch

- Revised the
  [`Lint()`](https://ijapesigan.github.io/rProject/reference/Lint.md)
  function.

## rProject 0.0.16

### Patch

- Added `tests` in exclusions in the
  [`Lint()`](https://ijapesigan.github.io/rProject/reference/Lint.md)
  function.

## rProject 0.0.15

### Patch

- Added `nolint.R` in exclusions in the
  [`Lint()`](https://ijapesigan.github.io/rProject/reference/Lint.md)
  function.

## rProject 0.0.14

### Patch

- Added `lib-2000-2009-manual` in
  [`BibLib()`](https://ijapesigan.github.io/rProject/reference/BibLib.md).

## rProject 0.0.13

### Patch

- Added `.sif` to
  [`BuildIgnore()`](https://ijapesigan.github.io/rProject/reference/BuildIgnore.md).

## rProject 0.0.12

### Patch

- Option to NOT delete `.sim` and `.sif` in
  [`CleanProj()`](https://ijapesigan.github.io/rProject/reference/CleanProj.md).

## rProject 0.0.11

### Patch

- Install `rhub` from CRAN.

## rProject 0.0.10

### Patch

- Added `".*\\.sif$` in
  [`BuildIgnore()`](https://ijapesigan.github.io/rProject/reference/BuildIgnore.md).

## rProject 0.0.9

### Patch

- Added the
  [`LatexTikzCompile()`](https://ijapesigan.github.io/rProject/reference/LatexTikzCompile.md)
  function and
  [`LatexMake()`](https://ijapesigan.github.io/rProject/reference/LatexMake.md)
  calls it before
  [`LatexCompile()`](https://ijapesigan.github.io/rProject/reference/LatexCompile.md).

## rProject 0.0.8

### Patch

- `knit::knit()` uses `envir = new.env()`.

## rProject 0.0.7

### Patch

- Exclude `R/methods.R` from linting in
  [`Lint()`](https://ijapesigan.github.io/rProject/reference/Lint.md).

## rProject 0.0.6

### Patch

- Edits to
  [`Clean()`](https://ijapesigan.github.io/rProject/reference/Clean.md)
  to keep `vignettes.bib` when `push = TRUE`.

## rProject 0.0.5

### Patch

- Option to build `bib.bib` from `lib-*` repositories using
  [`Bib()`](https://ijapesigan.github.io/rProject/reference/Bib.md).

## rProject 0.0.4

### Patch

- Added build tools for `Rcpp()` functions.

## rProject 0.0.3

### Patch

- Added the the function
  [`Bib()`](https://ijapesigan.github.io/rProject/reference/Bib.md) to
  generate `bib.bib` files for LateX, quarto, and vignettes.

## rProject 0.0.2

### Patch

- Added the argumnent `push` to
  [`Clean()`](https://ijapesigan.github.io/rProject/reference/Clean.md)
  for cleaning the directory in preparation for git push.

## rProject 0.0.1

### Patch

- Started version numbers.
