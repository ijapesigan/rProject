# Knit `.setup/latex/*.Rtex`

Knit `.setup/latex/*.Rtex`

## Usage

``` r
LatexKnit(path, file = NULL)
```

## Arguments

- path:

  Character string. Project path.

- file:

  Character string or `NULL`. One document (its name without the
  extension); `NULL` for all.

## Value

Called for its side effects; the value is not meaningful.

## Author

Ivan Jacob Agaloos Pesigan

## Examples

``` r
if (FALSE) { # \dontrun{
LatexKnit(path = getwd())
LatexKnit(path = getwd(), file = "paper-cover-letter")
} # }
```
