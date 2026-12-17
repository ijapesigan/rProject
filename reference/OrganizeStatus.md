# The Open Items of an Organize Project

Reads the tables of an organize project (type `"organize"` in
`.setup/scripts/project.R`): every `*.tsv` file in the project folder
whose first columns are `item`, `state`,
[`next`](https://rdrr.io/r/base/Control.html), and `updated`. A scope
adds its own columns after these; the extra columns are kept and not
printed. Prints the open items, one line each: those whose `state` is
not `done`, `closed`, `filed`, or `dropped`.

## Usage

``` r
OrganizeStatus(path)
```

## Arguments

- path:

  Character string. Project path.

## Value

Returns a data frame of the open items (`table`, `item`, `state`,
[`next`](https://rdrr.io/r/base/Control.html), `updated`), invisibly.

## Author

Ivan Jacob Agaloos Pesigan

## Examples

``` r
if (FALSE) { # \dontrun{
OrganizeStatus(path = getwd())
} # }
```
