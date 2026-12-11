#' The Preamble Lines for Added Text in Blue
#'
#' Defines `\new{...}`, which the clean copy writes around the text of
#' `\added` and `\replaced`. It is a macro and not `\textcolor`, which stops
#' at a paragraph break; `\begingroup` keeps the spacing of math, and `\relax`
#' keeps a space at the start of the text, which `\color` would drop. In the
#' PDF bookmarks, `\new{text}` is the text.
#'
#' @author Ivan Jacob Agaloos Pesigan
#'
#' @return Returns the lines (one character string, ending in a newline).
#'
#' @examples
#' \dontrun{
#' cat(.LatexCleanBlue())
#' }
#'
#' @keywords internal
#' @noRd
.LatexCleanBlue <- function() {
  paste0(
    "\\usepackage{xcolor}\n",
    "\\DeclareRobustCommand{\\new}[1]",
    "{\\begingroup\\color{blue}\\relax#1\\endgroup}\n",
    "\\makeatletter\\@ifpackageloaded{hyperref}",
    "{\\pdfstringdefDisableCommands{\\let\\new\\@firstofone}}{}",
    "\\makeatother\n"
  )
}
