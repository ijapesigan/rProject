# Give the Attachments of a Grant the Same Reference Numbers

NIH takes the reference list as a separate PDF, so the numbers in the
research strategy must be those of the bibliography. `GrantRefs()`
collects the keys cited in `.setup/latex/*.Rtex` and `*.tex` into
`.setup/latex/bib/grant-refs.tex` (one `\nocite{}`), which
`grant-preamble.tex` reads in every attachment: each one then numbers
the same sorted list, and only the bibliography prints it. `make latex`
runs it first.

## Usage

``` r
GrantRefs(path)
```

## Arguments

- path:

  Character string. Project path.

## Value

Returns the cited keys, invisibly.

## Details

A cited key that is not in `.setup/latex/bib/bib.bib` gives a warning.

## Author

Ivan Jacob Agaloos Pesigan

## Examples

``` r
if (FALSE) { # \dontrun{
GrantRefs(path = getwd())
} # }
```
