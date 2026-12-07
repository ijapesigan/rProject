#' Keep the Cited Entries of a Bibliography
#'
#' Splits a `.bib` text into entries (each starts with `@type{key,` at the
#' start of a line) and keeps those whose key is cited, with every
#' `@string`, `@preamble`, and `@comment`. With `"*"` among the keys
#' (`\nocite{*}`), every entry is kept.
#'
#' @author Ivan Jacob Agaloos Pesigan
#'
#' @param lines Character vector.
#'   The lines of the `.bib` file (or files).
#' @param keys Character vector.
#'   The cited keys (`.LatexCleanKeys()`).
#' @return Returns the kept lines (character vector).
#'
#' @examples
#' \dontrun{
#' .LatexCleanBib(
#'   lines = c("@article{a,", "  title = {A}", "}", "@book{b,", "}"),
#'   keys = "a"
#' )
#' }
#'
#' @keywords internal
#' @noRd
.LatexCleanBib <- function(lines,
                           keys) {
  if ("*" %in% keys) {
    lines
  } else {
    starts <- grep(pattern = "^[ \t]*@[A-Za-z]+[ \t]*[{(]", x = lines)
    if (length(x = starts) == 0) {
      character(length = 0L)
    } else {
      ends <- c(starts[-1] - 1L, length(x = lines))
      entry_type <- tolower(
        x = sub(
          pattern = "^[ \t]*@([A-Za-z]+).*$",
          replacement = "\\1",
          x = lines[starts]
        )
      )
      entry_key <- trimws(
        x = sub(
          pattern = "^[ \t]*@[A-Za-z]+[ \t]*[{(][ \t]*([^,]*),.*$",
          replacement = "\\1",
          x = lines[starts]
        )
      )
      keep <- entry_type %in% c("string", "preamble", "comment") |
        entry_key %in% keys
      # no entry is kept when the document cites nothing
      as.character(
        x = unlist(
          x = lapply(
            X = which(x = keep),
            FUN = function(k) {
              lines[starts[k]:ends[k]]
            }
          )
        )
      )
    }
  }
}
