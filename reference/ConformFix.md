# Fix What Conform Can Fix

Applies the `fix` rows of
[`Conform()`](https://ijapesigan.github.io/rProject/reference/Conform.md):
it writes the missing tier 1 template files and the files every package
has (from `reference` when it has them, else from rProject), and removes
the strays (`main.tex`, an empty `.tmp-r/`) from the working copy. It
never overwrites a file, and never touches a `decide` or `info` row. One
fix edits a file: a `csl:` line that is the URL of the APA style becomes
the local `apa.csl` that
[`Bib()`](https://ijapesigan.github.io/rProject/reference/Bib.md) writes
(`csl-remote`). Strays are removed only with `remove = TRUE`, and never
a locked copy. Then it keeps the records in step: it adds a "Structure
audit additions" section to the log `.setup/logs/YYYY-MM-DD-<topic>.md`
(made with
[`Log()`](https://ijapesigan.github.io/rProject/reference/Log.md) when
there is none; a fix-up with
[`FixUp()`](https://ijapesigan.github.io/rProject/reference/FixUp.md)
when the log was already pushed, that is, a row of
`.setup/logs/index.md` names it with a commit), with the files of the
send. It prints the files changed, the files to delete in the private
repository (the log lists them; the send deletes them), and the next
step, `.setup/scripts/send.sh` on the host. With `lint = TRUE` or
`tests = TRUE` it ends with a final re-check: the real `make lint` and
the unit tests, reported as in
[`Conform()`](https://ijapesigan.github.io/rProject/reference/Conform.md)
(never run otherwise). Nothing is committed or pushed.

## Usage

``` r
ConformFix(
  path = ".",
  reference = NULL,
  topic = "conform",
  remove = FALSE,
  lint = FALSE,
  tests = FALSE,
  log_dir = tempdir()
)
```

## Arguments

- path:

  Character string. The project folder.

- reference:

  Character string or `NULL`. The folder of a finished project to
  compare the file set with. With `NULL`, only the manifest and the
  rules are used.

- topic:

  Character string. The topic of the change-set log
  (`.setup/logs/YYYY-MM-DD-<topic>.md`).

- remove:

  Logical. If `TRUE`, remove the strays (`main.tex`, an empty `.tmp-r/`)
  from the working copy; otherwise they are only reported. A locked copy
  (a file in `.setup/r-dependencies/<lib>/` or `.setup/cpp/`) is never
  removed.

- lint, tests:

  Logical. If `TRUE`, run `make lint` or
  [`devtools::test()`](https://devtools.r-lib.org/reference/test.html)
  after the fixes, as in
  [`Conform()`](https://ijapesigan.github.io/rProject/reference/Conform.md).

- log_dir:

  Character string. The folder for the raw outputs of the final
  re-check.

## Value

Returns a list, invisibly, with the files written (`new`), the files
edited (`edited`), the files to delete in Overleaf (`overleaf`), the
local-only removals (`local`), the log (`NULL` when there was nothing to
fix), and `check`, the findings of the final re-check (`NULL` without
`lint` or `tests`).

## Author

Ivan Jacob Agaloos Pesigan

## Examples

``` r
if (FALSE) { # \dontrun{
ConformFix(path = getwd(), reference = "../devel-linearAlgebra")
} # }
```
