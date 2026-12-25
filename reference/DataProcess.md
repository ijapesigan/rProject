# Process Data

Execute R scripts in `data-process`.

## Usage

``` r
DataProcess(path, clean = FALSE)
```

## Arguments

- path:

  Character string. Project path.

- clean:

  Logical. Before running, remove the generated files in `data-process`:
  everything in a `results/` folder, and every `.Rds` file outside it.
  Files below `not-run/`, and a `.gitignore`, stay.

## Value

Called for its side effects; the value is not meaningful.

## Details

Every `.R` file below `.setup/data-process/` is sourced, in alphabetical
order of its path. A folder named `not-run/`, at any depth, is left
alone: its scripts are not sourced, and `clean = TRUE` does not remove
its files. The number of scripts left out is reported. Keep there a
script that belongs to the project but is not part of the build. It is
public unless the project's `.gitignore` lists it.

## Author

Ivan Jacob Agaloos Pesigan

## Examples

``` r
if (FALSE) { # \dontrun{
DataProcess(path = getwd())
} # }
```
