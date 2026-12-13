#' Copy Dependencies to from `.setup/r-dependencies` to `R`
#'
#' Replaces the copies in `R`: a helper renamed or deleted in
#' `.setup/r-dependencies/<set>` does not stay in `R` as `<set>-*.R`.
#' A set named after the package is left alone (the package's own files).
#' Writes the names of the other sets to `.setup/r-dependencies/libs.txt`,
#' the one file of the folder kept in the public export, so that the house
#' checks in CI know the locked copies in `R`.
#'
#' @author Ivan Jacob Agaloos Pesigan
#'
#' @inheritParams LibPaths
#' @return Called for its side effects; the value is not meaningful.
#' @examples
#' \dontrun{
#' Dependencies(path = getwd())
#' }
#' @export
Dependencies <- function(path) {
  if (
    file.exists(
      file.path(
        path,
        "DESCRIPTION"
      )
    )
  ) {
    deps <- list.files(
      path = file.path(
        path,
        ".setup",
        "r-dependencies"
      ),
      pattern = "\\.R$",
      full.names = TRUE,
      all.files = TRUE,
      recursive = TRUE
    )
    if (dir.exists(paths = file.path(path, ".setup", "r-dependencies"))) {
      .DependenciesLibs(path = path)
    }
    if (length(x = deps) > 0) {
      .DependenciesClean(path = path)
      file.copy(
        from = deps,
        to = file.path(
          path,
          "R"
        ),
        overwrite = TRUE
      )
    }
  } else {
    message(
      paste(
        path,
        "is not an R package."
      )
    )
  }
}
