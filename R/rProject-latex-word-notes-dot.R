#' The Notes for the Co-Authors in a Clean Copy
#'
#' Finds the notes that `LatexClean()` keeps (lines that hold only a comment
#' starting with `NOTE`, as `% NOTE (Ann): ...`) and joins consecutive
#' lines with the same author into one note.
#'
#' @author Ivan Jacob Agaloos Pesigan
#'
#' @param text Character string. The text of the clean copy.
#'
#' @return Returns a data frame, one row per note: `first` and `last` (its
#'   lines in `text`), `author` (the name in parentheses, else `"Note"`),
#'   and `text` (the note without `NOTE (name):`).
#'
#' @examples
#' \dontrun{
#' .LatexWordNotes(text = "% NOTE (Ann): Check this.\nText.")
#' }
#'
#' @keywords internal
#' @noRd
.LatexWordNotes <- function(text) {
  lines <- strsplit(x = text, split = "\n", fixed = TRUE)[[1]]
  is_note <- grepl(
    pattern = "^[[:space:]]*%[[:space:]]*NOTE([^A-Za-z]|$)",
    x = lines
  )
  rest <- sub(
    pattern = "^[[:space:]]*%[[:space:]]*NOTE[[:space:]]*",
    replacement = "",
    x = lines
  )
  named <- grepl(pattern = "^\\([^)]*\\)", x = rest)
  author <- ifelse(
    test = named,
    yes = trimws(
      x = sub(pattern = "^\\(([^)]*)\\).*$", replacement = "\\1", x = rest)
    ),
    no = "Note"
  )
  author[!nzchar(x = author)] <- "Note"
  rest <- sub(pattern = "^\\([^)]*\\)", replacement = "", x = rest)
  rest <- trimws(
    x = sub(pattern = "^[[:space:]]*:", replacement = "", x = rest)
  )
  notes <- data.frame(
    first = integer(length = 0L),
    last = integer(length = 0L),
    author = character(length = 0L),
    text = character(length = 0L)
  )
  for (j in which(x = is_note)) {
    n <- nrow(x = notes)
    if (n > 0L && notes$last[n] == j - 1L && notes$author[n] == author[j]) {
      notes$last[n] <- j
      notes$text[n] <- trimws(x = paste(notes$text[n], rest[j]))
    } else {
      notes[n + 1L, ] <- list(j, j, author[j], rest[j])
    }
  }
  notes
}
