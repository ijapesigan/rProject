#' Run the Tests in Parts
#'
#' Runs the files in `tests/testthat/` in `parts` R processes at the same time
#' and prints one summary line.
#' The parts are separate processes,
#' because tests change environment variables and library paths.
#' The files are spread over the parts by the time each took in the last run
#' (kept in the user's cache folder, per project).
#' `make test [PARTS=4] [FILTER=<regex>]` calls `Test()`;
#' `R CMD check` is not changed.
#'
#' @author Ivan Jacob Agaloos Pesigan
#'
#' @inheritParams LibPaths
#' @param parts Positive integer.
#'   Number of R processes; fewer when the node is busy.
#' @param filter Character string.
#'   Regular expression: only the test files whose name
#'   (without `test-` and `.R`) matches are run.
#'   `NULL` runs every file.
#' @param installed Logical.
#'   If `installed = TRUE`,
#'   the package is installed once in a temporary library
#'   and every part loads it from there.
#'   If `installed = FALSE`,
#'   every part loads the sources (`devtools::test()`).
#' @return Returns the results, one row per test, invisibly.
#'   Stops when a test fails or a part does not finish.
#' @examples
#' \dontrun{
#' Test(path = getwd(), parts = 4L, filter = "public")
#' }
#' @export
Test <- function(path,
                 parts = 4L,
                 filter = NULL,
                 installed = FALSE) {
  path <- normalizePath(path = path)
  files <- .TestFiles(path = path, filter = filter)
  results <- NULL
  if (length(x = files) == 0L) {
    message("\n\nTest(): no test files.\n\n")
  } else {
    results <- .TestRun(
      path = path,
      files = files,
      parts = parts,
      installed = installed
    )
  }
  invisible(x = results)
}
