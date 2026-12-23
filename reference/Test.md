# Run the Tests in Parts

Runs the files in `tests/testthat/` in `parts` R processes at the same
time and prints one summary line. The parts are separate processes,
because tests change environment variables and library paths. The files
are spread over the parts by the time each took in the last run (kept in
the user's cache folder, per project).
`make test [PARTS=4] [FILTER=<regex>]` calls `Test()`; `R CMD check` is
not changed.

## Usage

``` r
Test(path, parts = 4L, filter = NULL, installed = FALSE)
```

## Arguments

- path:

  Character string. Project path.

- parts:

  Positive integer. Number of R processes; fewer when the node is busy.

- filter:

  Character string. Regular expression: only the test files whose name
  (without `test-` and `.R`) matches are run. `NULL` runs every file.

- installed:

  Logical. If `installed = TRUE`, the package is installed once in a
  temporary library and every part loads it from there. If
  `installed = FALSE`, every part loads the sources
  ([`devtools::test()`](https://devtools.r-lib.org/reference/test.html)).

## Value

Returns the results, one row per test, invisibly. Stops when a test
fails or a part does not finish.

## Author

Ivan Jacob Agaloos Pesigan

## Examples

``` r
if (FALSE) { # \dontrun{
Test(path = getwd(), parts = 4L, filter = "public")
} # }
```
