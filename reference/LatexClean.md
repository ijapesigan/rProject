# Clean Copies of the LaTeX Documents (`make latexclean`)

Writes, for each LaTeX document with tracked changes and each response
letter, a folder that compiles on its own, for co-authors or a journal:
`.setup/latex/clean/<stem>/` holds the `.tex` with the changes accepted
(the text of `\added` and the new text of `\replaced` in blue, as
`\new{...}`) and without comments or `\todo` notes, its figures
(`figures/`) and local style files, a `bib.bib` with the cited entries
only, the `.bbl`, and the PDF; with `tracked = TRUE`, also
`<stem>-tracked.pdf` (the changes marked). With `zip = TRUE`, also
`.setup/latex/clean/<stem>.zip`.

## Usage

``` r
LatexClean(path, file = NULL, zip = TRUE, tracked = TRUE)
```

## Arguments

- path:

  Path to the project root.

- file:

  Character string or `NULL`. One document (`<stem>`, `<stem>.Rtex`, or
  `<stem>.tex`); `NULL` for every document with tracked changes and
  every response letter.

- zip:

  Logical. Also write `.setup/latex/clean/<stem>.zip`.

- tracked:

  Logical. Also compile the tracked-changes view (`<stem>-tracked.pdf`).

## Value

Returns the paths of the folders (invisibly).

## Details

The source is the knitted `.tex` in `detritus/tex/` (values filled in,
so no R is needed to compile it);
[`LatexKnit()`](https://ijapesigan.github.io/rProject/reference/LatexKnit.md)
runs first when a knitted file is missing or older than its source. Each
copy is compiled without the project's `latexmkrc`, and `LatexClean()`
stops if a compilation has errors, undefined citations or references, or
missing files.

The documents are those in `.setup/latex/` (`.Rtex` or `.tex`) that load
`changes` or `rproject-revision`, then the response letters (which load
`rproject-revision` with the option `letter`), or the one named by
`file`. A letter has no tracked changes, so it gets no tracked PDF, and
`LatexClean()` stops when a `\pg` or `\pp` key of a letter has no page
(it would print `??`). The other documents are named in a message
("skipped (no tracked changes)"), and so is a folder or zip in
`.setup/latex/clean/` that this run did not write and that is older than
its source ("stale"); nothing is deleted. When a tracked PDF does not
compile, the message adds the lines where deleted text holds a citation
or a footnote (the lint rule `tex-revision`), a likely cause. The markup
handled: `\added`, `\deleted`, `\replaced`, `\highlight`, `\comment`,
`\definechangesauthor`, `\listofchanges` (`changes`), `\todo`
(`todonotes`), and the revision anchors `\revlabel`; the block from
`% begin revision support` to `% end revision support` is dropped.

`.setup/latex/clean/` is private: its `.gitignore` keeps it out of the
public repository (the `.gitignore` too), and
[`Verify()`](https://ijapesigan.github.io/rProject/reference/Verify.md)
and
[`SizeCheck()`](https://ijapesigan.github.io/rProject/reference/SizeCheck.md)
skip it.

## Author

Ivan Jacob Agaloos Pesigan

## Examples

``` r
if (FALSE) { # \dontrun{
LatexClean(path = getwd())
LatexClean(path = getwd(), file = "paper-manuscript")
} # }
```
