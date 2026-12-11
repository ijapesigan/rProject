# Verify an Overleaf Push

Checks a push from Overleaf to the private GitHub repository against the
change-set log in `.setup/logs`.

## Usage

``` r
Verify(
  path,
  private = file.path(path, ".verify"),
  log = NULL,
  record = FALSE,
  error = TRUE
)
```

## Arguments

- path:

  Character string. Project path.

- private:

  Character string. Path to a clone of the private repository at the
  pushed commit. By default `.verify` in the project.

- log:

  Character string. File name of the change-set log in `.setup/logs`. If
  `NULL`, the log named in the pushed commit message
  (`Log: .setup/logs/<log>`), else the newest log with a pending push in
  `.setup/logs/index.md`.

- record:

  Logical. If `TRUE`, write the commit and the result in the log's
  "Pushes" table and in `.setup/logs/index.md`, filling the pending row,
  or adding a row when there is none.

- error:

  Logical. If `TRUE`, stop with an error when a check fails.

## Value

Returns a data frame of checks with the columns `check`, `status`, and
`detail`.

## Details

The checks, and when each fails:

- **New commit:** the commit is already recorded in `index.md`
  (`.verify` is stale, or there was no new push). Nothing is recorded.

- **Listed files:** a file listed under "Files to update in Overleaf" is
  missing from or differs in the private repository. The list is the one
  of the pushed commit: the section of the log with a code block that
  starts with the commit's first line (the top-level lists for the log's
  own commit message; the lists inside a later push's `##` section). If
  no block matches, every list in the log is used. A push with no list
  of its own compares the files of its commit instead; a difference is
  then a warning, as a commit may hold generated files, and an empty
  commit warns that nothing was checked.

- **Deletions:** a file listed under "Delete in Overleaf" is still in
  the private repository, or the pushed commit deleted a file the list
  does not name (a listed folder covers its files).

- **Unlisted changes:** (warning only) other files differ between the
  project and the private repository (`.setup/notes/claude.txt`, the
  resume commands, and `.setup/todo/`, the user's to-do list, are not
  counted).

- **Commit message:** (warning only) the last commit message does not
  end with `Log: .setup/logs/<log>`.

- **Secrets:**
  [`SecretScan()`](https://ijapesigan.github.io/rProject/reference/SecretScan.md)
  finds a token in the private repository.

- **Public export:** a file that `make auto` would publish is private
  (e.g., `.setup/ai/`, `.setup/logs/`, `.setup/repo/`, `AGENTS.md`) or
  larger than 50 MB.

- **Upload folder:** (warning only) the change set's upload folder
  (`<date>-<project>-<topic>` in the upload folder of
  [`Upload()`](https://ijapesigan.github.io/rProject/reference/Upload.md))
  holds a file the log does not list, or one that `make project` writes.

- **Repo info:** `.setup/repo/private-overleaf.md` is not an Overleaf
  project URL (for example, a share link, which grants access) or `none`
  (the project has no Overleaf mirror). Warning only: a file in
  `.setup/repo/` is missing, `private-github.md` differs from the
  `.verify` remote, or `public-github.md` differs from the repository in
  `clone.sh`.

- **Line length:** (package projects) a pushed `.R` file has a line over
  80 characters; the public CI lint fails on one.

- **Linked files:** (warning only) a file in
  `.setup/r-dependencies/<lib>/` differs from the pushed state of its
  library: `R/` of the `.verify` clone of the library project next to
  this one (`<lib>`, `devel-<lib>`, or `cran-<lib>`), else a local clone
  of the functions repository
  ([`Linked()`](https://ijapesigan.github.io/rProject/reference/Linked.md)).

- **Full text:** (warning only, `lib-*` projects) an entry this push
  adds has no full text in `.setup/notes/`, or a file there matches no
  entry
  ([`LibFullTextReport()`](https://ijapesigan.github.io/rProject/reference/LibFullTextReport.md)).

Generated files (e.g., `NAMESPACE`, `man/`), local folders (e.g.,
`.library`), and secret files are never compared.

The private repository must be cloned on the host, because SSH keys are
not available in the container. `.setup/scripts/verify.sh` clones or
pulls it into `.verify` (local only; never uploaded) and then calls
`Verify()`.

## Author

Ivan Jacob Agaloos Pesigan

## Examples

``` r
if (FALSE) { # \dontrun{
Verify(path = getwd())
} # }
```
