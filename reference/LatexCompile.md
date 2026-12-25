# Compile Output of `LatexKnit`

Runs `latexmk` on every `.tex` file, with 10 million extra words of
pdfTeX high memory (`extra_mem_top`), so that a long bibliography
compiles. A document whose last run failed (fatal error, TeX capacity
exceeded) stops `make latex` in GitHub Actions and gives a warning
locally: `latexmk -f` would otherwise leave a stub PDF and succeed.

## Usage

``` r
LatexCompile(path, clean = FALSE, file = NULL)
```

## Arguments

- path:

  Character string. Project path.

- clean:

  Logical. Clean `latexmk` output except `*.pdf`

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
LatexCompile(path = getwd())
} # }
```
