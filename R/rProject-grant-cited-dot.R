#' The Keys Cited in LaTeX Sources
#'
#' Reads the citation commands (`\parencite{}`, `\textcite{}`, and any other
#' `\...cite...{}`) from the sources, comments left out. The sources are
#' read, not the compiled documents, so that the keys are known before the
#' first compilation.
#'
#' @author Ivan Jacob Agaloos Pesigan
#'
#' @param files Character vector.
#'   Paths of `.Rtex` and `.tex` files.
#' @return Returns the unique keys, sorted (character vector).
#' @examples
#' \dontrun{
#' .GrantCited(files = "research-strategy.Rtex")
#' }
#' @keywords internal
#' @noRd
.GrantCited <- function(files) {
  text <- unlist(
    x = lapply(
      X = files,
      FUN = function(file) {
        lines <- sub(
          pattern = "(?<!\\\\)%.*$",
          replacement = "",
          x = readLines(con = file, warn = FALSE, encoding = "UTF-8"),
          perl = TRUE
        )
        paste(lines, collapse = " ")
      }
    )
  )
  pattern <- "\\\\[A-Za-z]*cite[A-Za-z]*\\*?\\s*(\\[[^]]*\\]\\s*)*\\{([^}]*)\\}"
  found <- unlist(
    x = regmatches(
      x = text,
      m = gregexpr(pattern = pattern, text = text, perl = TRUE)
    )
  )
  keys <- character(length = 0L)
  if (length(x = found) > 0L) {
    keys <- trimws(
      x = unlist(
        x = strsplit(
          x = sub(
            pattern = pattern,
            replacement = "\\2",
            x = found,
            perl = TRUE
          ),
          split = ",",
          fixed = TRUE
        )
      )
    )
  }
  sort(x = unique(x = keys[nzchar(x = keys)]))
}
