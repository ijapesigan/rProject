# Archive the Files of a Submitted Round (`make submitted`)

Copies the files a journal receives into
`.setup/submitted/YYYY-MM-DD-<round>/` (private; sent to the private
repository with the next change set, never published): for each
document, the clean PDF (`<stem>.pdf`), the tracked PDF
(`<stem>-tracked.pdf`) when it shows changes, and the zip of the clean
sources (`<stem>.zip`), all from `.setup/latex/clean/`
([`LatexClean()`](https://ijapesigan.github.io/rProject/reference/LatexClean.md)),
which is generated and stays on the machine. A `README.md` there records
what the files were built from: the private commit and whether the
sources differ from it, the share commit of each document, the image and
the rProject version of the lock, and the SHA-256 of each file.

## Usage

``` r
Submitted(
  path,
  round,
  file = NULL,
  journal = "",
  id = "",
  clone = .ShareDir(path = path),
  date = .LogDate()
)
```

## Arguments

- path:

  Path to the project root.

- round:

  Character string. The name of the round (`"r1"`, `"initial"`):
  letters, digits, `.`, `-`, and `_`.

- file:

  Character vector or `NULL`. The documents (`<stem>`, `<stem>.Rtex`, or
  `<stem>.tex`); `NULL` for every document with a clean copy.

- journal, id:

  Character strings. The journal and the manuscript number, for the
  README.

- clone:

  Character string. Path to the clone of the share repository.

- date:

  Character string. The date of the round (`YYYY-MM-DD`); today by
  default.

## Value

Returns the path of the round's folder invisibly.

## Details

The documents are every LaTeX document of the project that has a clean
copy, or the ones named in `file`. A tracked PDF with the same content
as the clean PDF (a supplement or a letter without tracked changes) is
left out, and the README says so.

`Submitted()` refuses, before it copies anything, when a clean PDF is
older than its source or a zip is missing or older than the clean copy
(run `make latexclean`), when the co-authors' edits in the share
repository are not ported
([`SharePull()`](https://ijapesigan.github.io/rProject/reference/SharePull.md)),
when the round's folder exists (a submitted round is final; a correction
is a new round), and when a file is over 50 MB. It warns when the
sources differ from the private commit, and when the share repository is
behind it. Nothing is committed: `.setup/scripts/send.sh` sends the
folder.

## Author

Ivan Jacob Agaloos Pesigan

## Examples

``` r
if (FALSE) { # \dontrun{
Submitted(path = getwd(), round = "r1", journal = "Emotion", id = "EMO-1")
} # }
```
