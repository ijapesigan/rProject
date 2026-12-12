# List the Edits in a Returned Word Copy (`make wordpull`)

Reads a Word copy made by
[`LatexWord()`](https://ijapesigan.github.io/rProject/reference/LatexWord.md)
that a co-author edited, and writes the edits as a Markdown list: each
insertion, deletion, and comment with its author, in its paragraph, and
then the edits made without Track Changes (the text against the copy
that was sent: the closest one in `versions/`). The edits are then
ported into the source by hand, as `\added`, `\deleted`, `\replaced`,
and `\comment`; the Word file is never converted back.

## Usage

``` r
WordPull(path, file, docx)
```

## Arguments

- path:

  Path to the project root.

- file:

  Character string. The document (`<stem>`, `<stem>.Rtex`, or
  `<stem>.tex`).

- docx:

  Character string. Path to the returned Word file.

## Value

Returns the path of the list
(`.setup/latex/clean/<stem>-word/incoming-<name>.md`) invisibly.

## Details

An edit in a table or to a number is flagged, since R may write it:
change it in the R code. Edits to formatting and images, and replies to
comments, are not listed. Nor are the comments that came from the notes
for the co-authors
([`LatexWord()`](https://ijapesigan.github.io/rProject/reference/LatexWord.md)):
those in the copy that was sent, or with the author and text of a note
in the clean copy.

## Author

Ivan Jacob Agaloos Pesigan

## Examples

``` r
if (FALSE) { # \dontrun{
WordPull(
  path = getwd(),
  file = "manuscript",
  docx = "manuscript-edited.docx"
)
} # }
```
