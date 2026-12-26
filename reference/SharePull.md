# Read the Co-Authors' Edits to a Shared Manuscript (`make sharepull`)

Compares the share repository (fetched by `.setup/scripts/share.sh`)
with the commit the working copy of the manuscript is in step with
(`.setup/repo/share-state.tsv`) and writes, in
`.setup/latex/clean/<stem>-incoming/` (private): `commits.txt` (who
changed what, and when), `incoming.diff` (the changes to `<stem>/`),
`new/` (the co-authors' version), and `new/<stem>-latexdiff.tex` with
its PDF when it compiles (the changes marked by latexdiff). The PDFs in
`<stem>/pdf/` and the Word copy in `<stem>/word/`
([`Share()`](https://ijapesigan.github.io/rProject/reference/Share.md))
are left out: they are for reading, and a returned Word copy goes
through
[`WordPull()`](https://ijapesigan.github.io/rProject/reference/WordPull.md).

## Usage

``` r
SharePull(path, file, clone = .ShareDir(path = path), done = FALSE)
```

## Arguments

- path:

  Path to the project root.

- file:

  Character string. One document (`<stem>`, `<stem>.Rtex`, or
  `<stem>.tex`).

- clone:

  Character string. Path to the clone of the share repository.

- done:

  Logical. If `TRUE`, record that the edits up to the share repository's
  head are ported.

## Value

Returns the path of the incoming folder, or with `done = TRUE` the new
base, invisibly.

## Details

The edits are then ported into the source (`.Rtex`) by hand, as tracked
changes (`\added`, `\deleted`, `\replaced`) and comments (`\comment`).
Text that R writes (numbers, tables, figures) is changed in the R code,
not in the knitted text. When the port is done, `done = TRUE` records
the share repository's head as the new base, so
[`Share()`](https://ijapesigan.github.io/rProject/reference/Share.md)
runs again.

Overleaf's review comments and tracked changes do not reach the share
repository: co-authors write comments as `% NAME: ...` lines.

## Author

Ivan Jacob Agaloos Pesigan

## Examples

``` r
if (FALSE) { # \dontrun{
SharePull(path = getwd(), file = "manuscript")
SharePull(path = getwd(), file = "manuscript", done = TRUE)
} # }
```
