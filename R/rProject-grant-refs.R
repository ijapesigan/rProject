#' Give the Attachments of a Grant the Same Reference Numbers
#'
#' NIH takes the reference list as a separate PDF, so the numbers in the
#' research strategy must be those of the bibliography. `GrantRefs()`
#' collects the keys cited in `.setup/latex/*.Rtex` and `*.tex` into
#' `.setup/latex/bib/grant-refs.tex` (one `\nocite{}`), which
#' `grant-preamble.tex` reads in every attachment: each one then numbers
#' the same sorted list, and only the bibliography prints it.
#' `make latex` runs it first.
#'
#' A cited key that is not in `.setup/latex/bib/bib.bib` gives a warning.
#'
#' @author Ivan Jacob Agaloos Pesigan
#'
#' @inheritParams LibPaths
#' @return Returns the cited keys, invisibly.
#' @examples
#' \dontrun{
#' GrantRefs(path = getwd())
#' }
#' @export
GrantRefs <- function(path) {
  latex <- file.path(path, ".setup", "latex")
  keys <- .GrantCited(
    files = list.files(
      path = latex,
      pattern = "\\.(Rtex|tex)$",
      full.names = TRUE
    )
  )
  text <- "% Written by rProject::GrantRefs() (make latex). Do not edit."
  if (length(x = keys) > 0L) {
    text <- c(text, paste0("\\nocite{", keys, "}"))
  }
  target <- file.path(latex, "bib", "grant-refs.tex")
  dir.create(
    path = dirname(path = target),
    showWarnings = FALSE,
    recursive = TRUE
  )
  # written only when it changed, so that latexmk does not rebuild
  old <- character(length = 0L)
  if (file.exists(target)) {
    old <- readLines(con = target, warn = FALSE)
  }
  if (!identical(x = old, y = text)) {
    writeLines(text = text, con = target)
  }
  bib <- file.path(latex, "bib", "bib.bib")
  if (file.exists(bib)) {
    entries <- .LatexCleanBib(
      lines = readLines(con = bib, warn = FALSE, encoding = "UTF-8"),
      keys = keys
    )
    known <- vapply(
      X = keys,
      FUN = function(key) {
        any(
          grepl(pattern = paste0("{", key, ","), x = entries, fixed = TRUE)
        )
      },
      FUN.VALUE = logical(length = 1)
    )
    if (any(!known)) {
      warning(
        paste0(
          "\n\nCited, but not in .setup/latex/bib/bib.bib: ",
          paste(keys[!known], collapse = ", "),
          "\n\n"
        ),
        call. = FALSE
      )
    }
  }
  message(
    paste0("\n\n", length(x = keys), " references cited in the grant.\n\n")
  )
  invisible(x = keys)
}
