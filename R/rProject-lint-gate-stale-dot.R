#' Is the Installed Package Older Than the Project?
#'
#' `lintr`'s `object_usage_linter` reads the installed package,
#' not the files of the project:
#' when the installed version is not the project's
#' (or the package is not installed),
#' it reports the project's new functions and arguments as unknown.
#' The public CI installs the package first, so it does not see these.
#' `.LintGate()` counts such findings and does not stop on them.
#'
#' @author Ivan Jacob Agaloos Pesigan
#'
#' @param path Character string or `NULL`. The project folder.
#'
#' @return Returns `TRUE` when the project has a `DESCRIPTION`
#'   and the installed version of its package differs from it
#'   or is missing; `FALSE` otherwise.
#'
#' @family Lint Functions
#' @keywords rProject lint internal
#' @noRd
.LintGateStale <- function(path) {
  stale <- FALSE
  if (!is.null(x = path)) {
    file <- file.path(path, "DESCRIPTION")
    if (file.exists(file)) {
      fields <- read.dcf(file = file, fields = c("Package", "Version"))
      package <- unname(obj = fields[1L, "Package"])
      version <- unname(obj = fields[1L, "Version"])
      if (!is.na(x = package) && !is.na(x = version)) {
        installed <- tryCatch(
          expr = as.character(x = utils::packageVersion(pkg = package)),
          error = function(e) {
            NA_character_
          }
        )
        stale <- is.na(x = installed) || !identical(x = installed, y = version)
      }
    }
  }
  stale
}
