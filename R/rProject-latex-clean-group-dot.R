#' Find the End of a Balanced LaTeX Group
#'
#' Returns the position of the character that closes the group opened at
#' `start` (`{...}` or `[...]`), skipping escaped characters (`\{`, `\%`).
#'
#' @author Ivan Jacob Agaloos Pesigan
#'
#' @param chars Character vector.
#'   The text, one character per element.
#' @param start Integer.
#'   Position of the opening character.
#' @param open Character string.
#'   The opening character.
#' @param close Character string.
#'   The closing character.
#' @return Returns the position of the closing character (integer).
#'
#' @examples
#' \dontrun{
#' .LatexCleanGroup(
#'   chars = strsplit(x = "{a{b}c}d", split = "")[[1]],
#'   start = 1L
#' )
#' }
#'
#' @keywords internal
#' @noRd
.LatexCleanGroup <- function(chars,
                             start,
                             open = "{",
                             close = "}") {
  n <- length(x = chars)
  if (start > n || chars[start] != open) {
    stop(
      paste0(
        "LatexClean: expected '",
        open,
        "' at: ",
        paste(chars[start:min(n, start + 40L)], collapse = "")
      ),
      call. = FALSE
    )
  }
  depth <- 0L
  i <- start
  end <- NA_integer_
  while (i <= n) {
    char <- chars[i]
    if (char == "\\") {
      i <- i + 2L
      next
    }
    if (char == open) {
      depth <- depth + 1L
    } else if (char == close) {
      depth <- depth - 1L
      if (depth == 0L) {
        end <- i
        break
      }
    }
    i <- i + 1L
  }
  if (is.na(x = end)) {
    stop(
      paste0(
        "LatexClean: unbalanced '",
        open,
        "' at: ",
        paste(chars[start:min(n, start + 40L)], collapse = "")
      ),
      call. = FALSE
    )
  }
  end
}
