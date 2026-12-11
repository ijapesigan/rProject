#' The Text of a Clean Copy Without the Blue
#'
#' Drops the lines of `.LatexCleanBlue()` and replaces each `\new{text}`
#' with its text, for the Word copy: pandoc does not keep the color.
#' A text without those lines is returned as it is.
#'
#' @author Ivan Jacob Agaloos Pesigan
#'
#' @param text Character string.
#'   The LaTeX text of a clean copy (one string).
#' @return Returns the text (character string).
#'
#' @examples
#' \dontrun{
#' .LatexCleanBlack(text = paste0(.LatexCleanBlue(), "a \\new{b}"))
#' }
#'
#' @keywords internal
#' @noRd
.LatexCleanBlack <- function(text) {
  blue <- .LatexCleanBlue()
  if (grepl(pattern = blue, x = text, fixed = TRUE)) {
    text <- sub(pattern = blue, replacement = "", x = text, fixed = TRUE)
    text <- .LatexWordReplace(
      text = text,
      command = "new",
      fun = function(args) {
        args[1]
      }
    )
  }
  text
}
