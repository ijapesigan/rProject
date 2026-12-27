#' Functions the Installed Package Lacks
#'
#' `lintr`'s `object_usage_linter` reads the installed package,
#' not the files of the project.
#' Compares the functions that the files in `R/` define
#' with the namespace of the installed package,
#' and names `make installlint` when one is missing.
#'
#' @author Ivan Jacob Agaloos Pesigan
#'
#' @param path Character string. The project folder.
#'
#' @return Returns the names of the missing functions, invisibly
#'   (none without a `DESCRIPTION` or an installed copy).
#'
#' @family Lint Functions
#' @keywords rProject lint internal
#' @noRd
.LintInstalled <- function(path) {
  missing_functions <- character(length = 0L)
  file <- file.path(path, "DESCRIPTION")
  if (file.exists(file)) {
    package <- unname(
      obj = read.dcf(file = file, fields = "Package")[1L, "Package"]
    )
    namespace <- tryCatch(
      expr = asNamespace(ns = package),
      error = function(e) {
        NULL
      }
    )
    if (!is.null(x = namespace)) {
      installed <- ls(name = namespace, all.names = TRUE)
      defined <- unlist(
        x = lapply(
          X = list.files(
            path = file.path(path, "R"),
            pattern = "\\.R$",
            full.names = TRUE
          ),
          FUN = function(source) {
            # a top-level `name <- function(...)`; a file that does not parse
            # is lintr's to report
            code <- tryCatch(
              expr = parse(file = source, keep.source = FALSE),
              error = function(e) {
                expression()
              }
            )
            unlist(
              x = lapply(
                X = as.list(x = code),
                FUN = function(x) {
                  is_function <- is.call(x = x) &&
                    identical(x = x[[1L]], y = as.name(x = "<-")) &&
                    is.name(x = x[[2L]]) &&
                    is.call(x = x[[3L]]) &&
                    identical(x = x[[3L]][[1L]], y = as.name(x = "function"))
                  if (is_function) {
                    as.character(x = x[[2L]])
                  }
                }
              )
            )
          }
        )
      )
      missing_functions <- setdiff(x = defined, y = installed)
    }
  }
  if (length(x = missing_functions) > 0L) {
    message(
      "The installed ",
      package,
      " is older than R/ (no ",
      missing_functions[1L],
      "()): make installlint."
    )
  }
  invisible(x = missing_functions)
}
