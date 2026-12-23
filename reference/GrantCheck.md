# Check the Attachments of a Grant Application

Compares each PDF in `.setup/latex/pdf/` with `.setup/grant/limits.tsv`
(one row per attachment: when it is required, and its limits), and
reports the days left and the budget from `.setup/grant/grant.dcf`.

## Usage

``` r
GrantCheck(path, error = FALSE, today = Sys.Date())
```

## Arguments

- path:

  Character string. Project path.

- error:

  Logical. If `TRUE`, stop with an error when a check fails.

- today:

  Date. The day the days left are counted from.

## Value

Returns a data frame with the columns `attachment`, `status`, and
`detail`, invisibly.

## Details

- **Errors**: a required attachment that is missing, too many pages, a
  project summary with too many lines, paper larger than letter, a font
  that is not embedded, an encrypted file, a file name the sponsor does
  not take, text still to be written, and a budget above the cap.

- **Warnings**: text in the margins, characters below 11 points, more
  than 15 characters or six lines per inch, and the count of sentences.
  They are estimated from positions in the PDF: look at the page. Also a
  PDF older than its source, and a date that is missing or past.

Of the files in `.setup/grant/forms/` (certified forms, signed letters),
only the name is checked. The limits are the sponsor's general ones: the
text of the funding opportunity comes first, so change `limits.tsv` when
it differs.

## Author

Ivan Jacob Agaloos Pesigan

## Examples

``` r
if (FALSE) { # \dontrun{
GrantCheck(path = getwd())
} # }
```
