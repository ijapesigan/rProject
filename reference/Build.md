# Build Package

`R CMD check` stops the build on a warning, when R is not interactive.
The environment variable `RCMDCHECK_ERROR_ON` (`never`, `error`,
`warning`, or `note`) sets another level.

## Usage

``` r
Build(path, vignettes = FALSE, dependencies = FALSE)
```

## Arguments

- path:

  Character string. Project path.

- vignettes:

  Logical. Build vignettes.

- dependencies:

  Logical. Install package dependencies.

## Value

Called for its side effects; the value is not meaningful.

## Author

Ivan Jacob Agaloos Pesigan

## Examples

``` r
if (FALSE) { # \dontrun{
Build(path = getwd())
} # }
```
