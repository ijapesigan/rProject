# Write a Word Copy of a Manuscript (`make word`)

Converts the clean copy of one LaTeX document (see
[`LatexClean()`](https://ijapesigan.github.io/rProject/reference/LatexClean.md))
to Word, for co-authors who do not use LaTeX. The LaTeX PDF is the real
version: the Word file is a copy to read, edit, and comment on, and it
is never converted back.
[`WordPull()`](https://ijapesigan.github.io/rProject/reference/WordPull.md)
lists the edits and comments of a returned copy, to be ported into the
source.

## Usage

``` r
LatexWord(path, file, latexclean = TRUE)
```

## Arguments

- path:

  Path to the project root.

- file:

  Character string. One document (`<stem>`, `<stem>.Rtex`, or
  `<stem>.tex`).

- latexclean:

  Logical. If `TRUE`, run
  [`LatexClean()`](https://ijapesigan.github.io/rProject/reference/LatexClean.md)
  first. If `FALSE`, convert the existing clean copy.

## Value

Returns the path of the Word file invisibly.

## Details

The text, citations (APA), reference list, equations, tables, figures
(as PNG, TikZ pictures too), and the numbers of cross-references are
kept; the blue of added text is only in the PDF. The notes for the
co-authors (lines `% NOTE (name): ...`, which
[`LatexClean()`](https://ijapesigan.github.io/rProject/reference/LatexClean.md)
keeps) become Word comments by that name on the next paragraph;
[`WordPull()`](https://ijapesigan.github.io/rProject/reference/WordPull.md)
leaves them out of its list. The layout is simple: double spaced, with
the tables and figures where the source has them. An apa7 document in
journal mode (`jou`) is converted in manuscript mode (`man`), also in
the PDF next to the Word file; the source keeps its mode. `LatexWord()`
stops when a table, a figure, or a citation is missing from the Word
file, and lists smaller losses in `report.txt`.

The output is in `.setup/latex/clean/<stem>-word/` (private): the
`<stem>.docx`, the PDF to send with it, `report.txt`, and `versions/`
with every copy made, which
[`WordPull()`](https://ijapesigan.github.io/rProject/reference/WordPull.md)
compares with. It needs pandoc, latexmk, and, for PDF figures, pdftoppm.

## Author

Ivan Jacob Agaloos Pesigan

## Examples

``` r
if (FALSE) { # \dontrun{
LatexWord(path = getwd(), file = "manuscript")
} # }
```
