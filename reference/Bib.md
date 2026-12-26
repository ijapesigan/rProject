# Consolidate .bib Files into a Single File

Joins the `.bib` files in `.setup/latex/bib` into `bib.bib`, verbatim
and in file-name order, and copies it to `.setup/quarto/bib/quarto.bib`
and `vignettes/vignettes.bib` when those folders exist. It also copies
the APA citation style that rProject ships (`inst/csl/apa.csl`) beside
them, as `.setup/quarto/bib/apa.csl` and `vignettes/apa.csl`, so that
`csl: apa.csl` renders without the network. Without sources (a clone of
the repository, which has only `bib.bib`), the existing `bib.bib` is
copied. The source files are never rewritten: in `lib-*` projects they
are the entries themselves (one entry per file, ASCII with LaTeX
accents).
[`LibCheck()`](https://ijapesigan.github.io/rProject/reference/LibCheck.md)
validates them with biber.

## Usage

``` r
Bib(path, bib_lib = FALSE)
```

## Arguments

- path:

  Character string. Project path.

- bib_lib:

  Logical. If `bib_lib = TRUE`, build `bib.bib` from the public `lib-*`
  GitHub repositories (`make bib` does so in rProject,
  `make bibrproject` anywhere). If none can be cloned, the previous
  `bib.bib` is kept.

## Value

Called for its side effects; the value is not meaningful.

## Author

Ivan Jacob Agaloos Pesigan

## Examples

``` r
if (FALSE) { # \dontrun{
Bib(path = getwd())
} # }
```
