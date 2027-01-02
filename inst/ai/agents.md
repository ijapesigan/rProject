# {{project}}

This project follows the house rules in your global instructions
(`~/.claude/CLAUDE.md`, `~/.codex/AGENTS.md`, `~/.copilot/copilot-instructions.md`).
This file adds only what is specific to this project.

**Read `.setup/ai/project.md` first.** It holds the project facts that the user
maintains (aims, data, notation, co-authors, open issues).

## Project

- Name: `{{project}}`
- Type: {{types}}
- Private repository: {{private_github}} (primary: `send.sh` pushes here)
- Overleaf mirror: {{private_overleaf}} (`none`: no mirror; a manuscript is also shared through
  the share repository in `.setup/repo/share-github.md`, `share.sh`)
- Public repository: {{public_github}} (`make auto` pushes here)
- These come from `.setup/repo/` (private). `make verify` checks the private
  repository; PUB checks the public one.
- The standards are rProject as pushed, in `$RPROJECT/.verify` (where `RPROJECT` is set). Read its
  `vignettes/structure.Rmd`, `NEWS.md`, and `.setup/ai/specs/` only when a task touches structure.
  Where they differ from this project's installed rProject (`make tree`, the lock), the installed
  version wins.
- Old logs and closed specs are packed by month (`.setup/logs/archive/`, `.setup/ai/specs/archive/`; `index.tsv`
  there lists them): read one with `bash ../rProject/.verify/.setup/scripts/rp unpack <file>`, never by hand.
- Image: **the user chooses it** and runs
  `apptainer exec -B ~/work:$(readlink -f ~/work) <image> make <target>` (on Roar, add `-B /scratch/ibp5092`);
  R is not installed on the host.
  Do not pick an image. When a command needs one, ask, or give the command
  with `<image>` for the user to fill in. `.setup/ai/project.md` may note the
  image the project usually uses.

## Folder map

| Folder | Contents |
|---|---|
{{folders}}

## Make targets

| Target | Does |
|---|---|
| `make all` | build, docs, LaTeX, pkgdown, quarto, coverage |
| `make lint` | style and lint the R code, and report Overleaf limits |
| `make test [PARTS=4] [FILTER=<regex>]` | run the test files in parts, each in its own R process; one summary line (packages) |
| `make sizecheck` | check Overleaf limits; run before uploading |
| `make spec TOPIC=<topic>` | start a spec for a change set |
| `make log TOPIC=<topic> SUMMARY="..."` | write the change-set log and its file list (`UPDATE=TRUE` refreshes the list) |
| `make verify RECORD=TRUE` | verify and record a push (`send.sh` runs it). The user's pushes from Overleaf need no keyword: every pull (`verify.sh`) copies and records them (`O2G: <n> commits, <n> files`). On Roar, first run `bash .setup/scripts/verify.sh` on the host to pull. |
| `make send TOPIC=<topic>` | commit the log's files to `.verify`; on the host, `bash .setup/scripts/send.sh <image> <topic>` also pushes and verifies (once the checks pass; no second approval) |
| `make share FILE=<stem>` | the clean copy of a manuscript to the share repository; on the host, `bash .setup/scripts/share.sh <image> <stem>` also pushes |
| `make sharepull FILE=<stem>` | the co-authors' edits in `.setup/latex/clean/<stem>-incoming/`; `DONE=TRUE` once they are ported (`share.sh <image> <stem> pull` / `done`) |
| `make word FILE=<stem>` | a Word copy of the clean document in `.setup/latex/clean/<stem>-word/`, for co-authors who do not use LaTeX; the user sends it with the PDF |
| `make submitted ROUND=<name>` | after the user says a round was submitted: its files (clean PDFs, tracked PDFs, zips, a README with the commits and SHA-256) in `.setup/submitted/YYYY-MM-DD-<round>/` (private; sent with the change set; a round is final) |
| `make wordpull FILE=<stem> DOCX=<file>` | the edits and comments in a returned Word copy (`incoming-<name>.md`), to port into the `.Rtex`; never convert the Word file back |
| `make linked` | compare `.setup/r-dependencies/` with the pushed state of each library |
| `make auto` | publish to the public repository (checks the remote and the export first) |
| `make release` | `make all`, the secret scan, then `make auto`; stops at the first failure |
| `make dotfiles` | install the shell, tmux, Vim, and xterm files from rProject (`make all` does not) |
| `make tree` | the project's folders and what each is for; flags missing and non-standard folders |
| `make conform` | compare the project with the standard (`REFERENCE=<project>`, `REMOTE=TRUE`); `FIX=TRUE` writes the `fix` rows, then the log (`send.sh` sends it) |
| `make project` | settings, template files; restores `.setup/scripts/rproject.lock` (rProject, image, snapshot) |
| `make upgrade` | move to the newest rProject; the next `make auto` updates the lock. Never upgrade a package the image has: add it to the image |
{{targets}}

## Generated files: never edit by hand

`NAMESPACE`, `man/`, `README.md`, `CITATION.cff`, `LICENSE*`, `.Rbuildignore`,
`project.Rproj`, `R/RcppExports.R`, `src/RcppExports.cpp`, `*/bib.bib`,
`vignettes/*.Rmd` built from `.setup/vignettes/`, `.setup/latex/pdf/`,
`.setup/latex/figures/`, `data/*.rda`. Change their sources and run `make`.

## Overleaf and generated files

- Generated files may stay in the private repository and the Overleaf mirror as regular files; a
  template change reaches them with the project's next send (`Verify()` skips them).
- Without Overleaf (`private-overleaf.md` is `none`, no share repository), the private repository keeps
  only the `Makefile` and the `.gitignore` files of the template: `make log` lists the others under
  "Delete", and the send deletes them there. In a fresh clone, `make project` writes them.
- Else keep the `Makefile`, `project.Rproj`, the `.gitignore` files, and the scripts the project's own build
  uses. Remove only `.setup/scripts/*` except `project.R`.
- A copy without the `Makefile`: `Rscript -e 'rProject::Template(getwd())'` once, then `make`.

## Copies of the source libraries

Files in `.setup/r-dependencies/<lib>/` are copies of `R/<file>` in the source
library project `<lib>` (next to the projects), shared with other projects.
They are regular files, not links.

- Keep them identical, byte by byte, to the library's files (`cmp`).
- To change one, change it in the library project first (its own spec, log, and
  send); then copy it into each project that has it and send the copies with
  that project's next change set. The reply and the log name them.
- Copy only a library's pushed and verified state.
- `make linked` compares the files with each library's `.verify` clone, or, when the library is not next to this
  project, with the clone that `verify.sh` keeps in `<work>/.clones/` (`FUNCTIONS=<path>`: another folder). Copy from
  there too; change a library only in its own project (`clone-private.sh` brings it back).

## Size

Overleaf's GitHub sync stops above 7 MB of editable text and caps text files at
2 MB. Keep large data compressed (binary, e.g. `.Rds` or `.xz`) and never store
the same file twice. `make sizecheck` reports problems.
{{sections}}
