#' The Rules of a Makefile
#'
#' Reads the rule lines of a `Makefile` (`target: prerequisites`, also
#' several targets on one line, as in `clone release auto:`). A target may
#' have letters, digits, dots, dashes, and underscores. Special targets
#' (`.PHONY`), variable lines (`X = a`, `X := a`, `X ?= a`, `X ::= a`),
#' recipes, and comments are not rules.
#'
#' @author Ivan Jacob Agaloos Pesigan
#'
#' @param file Character string.
#'   Path of the `Makefile`.
#' @return Returns a named list: one entry per target, with its
#'   prerequisites (character vector, in the order of the file).
#'   An empty list when the file has no rules or does not exist.
#' @examples
#' \dontrun{
#' names(x = .AITargetsRules(file = "Makefile"))
#' .AITargetsRules(file = "Makefile")[["all"]]
#' }
#' @keywords internal
#' @noRd
.AITargetsRules <- function(file) {
  rules <- list()
  if (file.exists(file)) {
    name <- "[A-Za-z0-9_][A-Za-z0-9_.-]*"
    pattern <- paste0(
      "^(",
      name,
      "([ \t]+",
      name,
      ")*)[ \t]*::?([^=:].*|)$"
    )
    lines <- readLines(con = file, warn = FALSE)
    lines <- lines[grepl(pattern = pattern, x = lines)]
    words <- function(x) {
      x <- strsplit(x = trimws(x = x), split = "[ \t]+")[[1]]
      x[nzchar(x = x)]
    }
    for (line in lines) {
      targets <- words(
        x = sub(pattern = pattern, replacement = "\\1", x = line)
      )
      # prerequisites: up to a comment, a recipe (;), or order-only (|)
      needs <- words(
        x = sub(
          pattern = "[#;|].*$",
          replacement = "",
          x = sub(pattern = "^[^:]*::?", replacement = "", x = line)
        )
      )
      for (target in targets) {
        rules[[target]] <- c(rules[[target]], needs)
      }
    }
  }
  rules
}
