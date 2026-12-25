# Data Analysis

Execute R scripts in `data-analysis`.

## Usage

``` r
DataAnalysis(path, clean = FALSE)
```

## Arguments

- path:

  Character string. Project path.

- clean:

  Logical. Before running, remove the generated files in `data-process`
  and `data-analysis`: everything in a `results/` folder, and every
  `.Rds` file outside it. Files below `not-run/`, and a `.gitignore`,
  stay.

## Value

Called for its side effects; the value is not meaningful.

## Details

[`DataProcess()`](https://ijapesigan.github.io/rProject/reference/DataProcess.md)
runs first. Then every `.R` file below `.setup/data-analysis/` is
sourced, in alphabetical order of its path. A folder named `not-run/`,
at any depth, is left alone: its scripts are not sourced, and
`clean = TRUE` does not remove its files. The number of scripts left out
is reported. Keep there a script that belongs to the project but is not
part of the build. It is public unless the project's `.gitignore` lists
it.

## Author

Ivan Jacob Agaloos Pesigan

## Examples

``` r
if (FALSE) { # \dontrun{
DataAnalysis(path = getwd())
} # }
```
