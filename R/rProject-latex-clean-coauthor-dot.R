#' The Revision Packages for the Co-Authors of a Clean Copy
#'
#' The lines that `.LatexCleanText()` puts before `\\begin{document}` of a
#' clean copy whose source loaded `changes`, `todonotes`, or
#' `rproject-revision`: `changes` and `todonotes` with their default
#' settings, so that the co-authors can mark their edits (`\\added`,
#' `\\deleted`, `\\replaced`) and notes (`\\todo`) in the shared copy, and
#' `SharePull()` can read them.
#'
#' @author Ivan Jacob Agaloos Pesigan
#'
#' @return Returns the lines, ending with `\\begin{document}` (character
#'   string).
#'
#' @examples
#' \dontrun{
#' .LatexCleanCoauthor()
#' }
#'
#' @keywords internal
#' @noRd
.LatexCleanCoauthor <- function() {
  paste0(
    "\\usepackage{changes}\n",
    "\\usepackage{todonotes}\n",
    "\\setlength{\\marginparwidth}{2cm}\n",
    "\\begin{document}"
  )
}
