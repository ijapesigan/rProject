#' Data Analysis
#'
#' Execute R scripts in `data-analysis`.
#'
#' [DataProcess()] runs first.
#' Then every `.R` file below `.setup/data-analysis/` is sourced, in
#' alphabetical order of its path.
#' A folder named `not-run/`, at any depth, is left alone:
#' its scripts are not sourced, and `clean = TRUE` does not remove its
#' files. The number of scripts left out is reported.
#' Keep there a script that belongs to the project but is not part of
#' the build. It is public unless the project's `.gitignore` lists it.
#'
#' @author Ivan Jacob Agaloos Pesigan
#'
#' @inheritParams LibPaths
#' @param clean Logical.
#'   Before running, remove the generated files in `data-process`
#'   and `data-analysis`:
#'   everything in a `results/` folder, and every `.Rds` file outside it.
#'   Files below `not-run/`, and a `.gitignore`, stay.
#' @return Called for its side effects; the value is not meaningful.
#' @examples
#' \dontrun{
#' DataAnalysis(path = getwd())
#' }
#' @export
DataAnalysis <- function(path,
                         clean = FALSE) {
  DataProcess(
    path = path,
    clean = clean
  )
  .DataRun(
    dir = file.path(
      path,
      ".setup",
      "data-analysis"
    ),
    clean = clean
  )
}
