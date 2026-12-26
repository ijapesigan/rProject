# Share the Clean Copy of a Manuscript (`make share`)

Writes the clean copy of one manuscript with
[`LatexClean()`](https://ijapesigan.github.io/rProject/reference/LatexClean.md)
and puts it in the clone of the share repository, in the folder
`<stem>/`, for the Overleaf project that the co-authors edit. The share
repository is named in `.setup/repo/share-github.md`; its clone is
`<work>/share/<project>/`, outside the project. The clean `.tex`, its
figures and styles, and `bib.bib` are shared for editing; the `.bbl` and
the zip are not (Overleaf compiles the copy).

## Usage

``` r
Share(
  path,
  file,
  clone = .ShareDir(path = path),
  latexclean = TRUE,
  word = NULL
)
```

## Arguments

- path:

  Path to the project root.

- file:

  Character string. One document (`<stem>`, `<stem>.Rtex`, or
  `<stem>.tex`).

- clone:

  Character string. Path to the clone of the share repository.

- latexclean:

  Logical. If `TRUE`, run
  [`LatexClean()`](https://ijapesigan.github.io/rProject/reference/LatexClean.md)
  first, with the tracked view. If `FALSE`, share the existing clean
  copy.

- word:

  Logical. If `TRUE`, share the Word copy (the `.docx`) in
  `<stem>/word/`. If `NULL` (the default), `TRUE` unless the environment
  variable `RPROJECT_SHARE_WORD` is `FALSE`
  (`share.sh <image> <stem> noword`).

## Value

Returns the SHA of the share commit invisibly (`NA` when nothing
changed).

## Details

The PDFs are shared for reading, in `<stem>/pdf/`, at every share and
with or without the Word copy: the clean PDF (`<stem>.pdf`), the
reference copy of the document for every co-author, and the tracked PDF
(`<stem>-tracked.pdf`) when the document has tracked changes (a response
letter has none).

With `word = TRUE` (the default), `Share()` also writes the Word copy
([`LatexWord()`](https://ijapesigan.github.io/rProject/reference/LatexWord.md))
and puts the `.docx` in `<stem>/word/`, for co-authors who edit in Word;
it is made at every share, from the same clean copy. It stops before it
commits when the Word copy is not complete. The folders `pdf/` and
`word/` are not edits to port:
[`SharePull()`](https://ijapesigan.github.io/rProject/reference/SharePull.md)
and the check below ignore them. The first share with this layout
removes the `word/<stem>.pdf` of rProject 0.0.152 and older.

`Share()` refuses when the share repository changed `<stem>/` after the
last share or port (`.setup/repo/share-state.tsv`): run
[`SharePull()`](https://ijapesigan.github.io/rProject/reference/SharePull.md)
first, port the edits into the source, and mark them with
`SharePull(done = TRUE)`. After a document is renamed or archived (no
source in `.setup/latex/`), the next `Share()` of any document removes
its old folder, unless the co-authors changed it.

It commits but does not push: `.setup/scripts/share.sh`, on the host,
fetches the clone first and pushes after. Then click "Pull GitHub
changes into Overleaf" in the share project.

## Author

Ivan Jacob Agaloos Pesigan

## Examples

``` r
if (FALSE) { # \dontrun{
Share(path = getwd(), file = "manuscript")
} # }
```
