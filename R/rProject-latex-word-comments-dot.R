#' The Notes for the Co-Authors as Word Comments
#'
#' Replaces each note of a clean copy (`.LatexWordNotes()`) with an
#' environment `rprojectnote` (the author, then the text), which pandoc
#' reads as a div and `inst/word/word.lua` writes as a Word comment on the
#' next paragraph. Notes before `\\begin{document}` move to the start of the
#' document.
#'
#' @author Ivan Jacob Agaloos Pesigan
#'
#' @param text Character string. The text of the clean copy.
#'
#' @return Returns the text (character string).
#'
#' @examples
#' \dontrun{
#' .LatexWordComments(text = "% NOTE (Ann): Check this.\n\nText.")
#' }
#'
#' @keywords internal
#' @noRd
.LatexWordComments <- function(text) {
  notes <- .LatexWordNotes(text = text)
  if (nrow(x = notes) == 0L) {
    return_value <- text
  } else {
    lines <- strsplit(x = text, split = "\n", fixed = TRUE)[[1]]
    block <- paste0(
      "\n\\begin{rprojectnote}\n",
      .LatexWordEscape(x = notes$author),
      "\n\n",
      .LatexWordEscape(x = notes$text),
      "\n\\end{rprojectnote}\n"
    )
    begin <- grep(pattern = "\\\\begin\\{document\\}", x = lines)[1]
    early <- !is.na(x = begin) & notes$first < begin
    lines[notes$first] <- ifelse(test = early, yes = "", no = block)
    drop <- unlist(
      x = mapply(
        FUN = function(first, last) {
          seq_len(length.out = last - first) + first
        },
        notes$first,
        notes$last,
        SIMPLIFY = FALSE
      )
    )
    if (any(early)) {
      lines[begin] <- paste0(
        lines[begin],
        "\n",
        paste(block[early], collapse = "")
      )
    }
    if (length(x = drop) > 0L) {
      lines <- lines[-drop]
    }
    return_value <- paste(lines, collapse = "\n")
  }
  return_value
}
