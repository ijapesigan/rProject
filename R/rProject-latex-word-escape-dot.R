#' Plain Text as LaTeX
#'
#' Escapes the characters that LaTeX reads as markup, so that pandoc reads
#' the text as it is (the text of a note may name `\\added{...}`).
#'
#' @author Ivan Jacob Agaloos Pesigan
#'
#' @param x Character vector. Plain text.
#'
#' @return Returns the text with `\`, `{`, `}`, `$`, `&`, `%`, `#`, `_`,
#'   `^`, and `~` escaped (character vector).
#'
#' @examples
#' \dontrun{
#' .LatexWordEscape(x = "\\added{new} 50%")
#' }
#'
#' @keywords internal
#' @noRd
.LatexWordEscape <- function(x) {
  x <- gsub(pattern = "\\", replacement = "\001", x = x, fixed = TRUE)
  x <- gsub(pattern = "([{}$&%#_])", replacement = "\\\\\\1", x = x)
  x <- gsub(
    pattern = "^",
    replacement = "\\textasciicircum{}",
    x = x,
    fixed = TRUE
  )
  x <- gsub(
    pattern = "~",
    replacement = "\\textasciitilde{}",
    x = x,
    fixed = TRUE
  )
  gsub(pattern = "\001", replacement = "\\textbackslash{}", x = x, fixed = TRUE)
}
