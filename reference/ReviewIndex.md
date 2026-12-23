# List the Peer Reviews

Reads `.setup/review/review.dcf` of each project of type `"review"` in
the work folder and writes one row per review to
`<work>/Review-index.md`, the open reviews first (by due date). Only
that file is read: never the manuscript. The table is written between
two marker lines; the rest of the file (the user's own notes) is kept.
The index is local only, as the reviews are.

## Usage

``` r
ReviewIndex(work)
```

## Arguments

- work:

  Character string. The folder that holds the projects.

## Value

Returns the table as a data frame, invisibly.

## Author

Ivan Jacob Agaloos Pesigan

## Examples

``` r
if (FALSE) { # \dontrun{
ReviewIndex(work = dirname(path = getwd()))
} # }
```
