# Compare the Copies of the Source Libraries

The files in `.setup/r-dependencies/<lib>/` are copies of the files in
`R/` of the library `<lib>`, regular files that go up with each send.
They are changed only in the library. `Linked()` compares each one, by
content, with the pushed state of its library: `R/` of the `.verify`
clone of the library project next to this one (`<lib>`, `devel-<lib>`,
or `cran-<lib>`).

## Usage

``` r
Linked(path, functions = NULL)
```

## Arguments

- path:

  Character string. Project path.

- functions:

  Character string or `NULL`. A folder that holds the libraries as
  `<lib>/<file>`, to compare with instead of the `.verify` clones.

## Value

Returns a data frame with the columns `file` and `status`, invisibly.

## Details

The status of a file is `same`, `differs`, `name differs` (the source
has only the `-dot` variant of the name), `no source` (the library does
not have the file), or `not checked` (no `.verify` clone of the
library).

## Author

Ivan Jacob Agaloos Pesigan

## Examples

``` r
if (FALSE) { # \dontrun{
Linked(path = getwd())
} # }
```
