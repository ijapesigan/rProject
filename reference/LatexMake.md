# Compile Output of `LatexKnit`

Knits and compiles every document. A response letter (a document that
loads `rproject-revision` with the option `letter`) takes its page
numbers from the manuscript's last compilation, so each letter whose
pages differ from the new ones is then knitted and compiled once more:
one `make latex` is enough, also after `make clean`. A `\pg` or `\pp`
key that still has no page (no `\revlabel` with that name) gives a
warning that names it;
[`LatexClean()`](https://ijapesigan.github.io/rProject/reference/LatexClean.md)
stops on it.

## Usage

``` r
LatexMake(path, clean = FALSE)
```

## Arguments

- path:

  Character string. Project path.

- clean:

  Logical. Clean `latexmk` output except `*.pdf`

## Value

Called for its side effects; the value is not meaningful.

## Author

Ivan Jacob Agaloos Pesigan

## Examples

``` r
if (FALSE) { # \dontrun{
LatexMake(path = getwd())
} # }
```
