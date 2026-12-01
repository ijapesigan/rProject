#' The Cited Keys of Compiled LaTeX Documents
#'
#' Reads the citation keys from each document's `.bcf` (biblatex) and
#' `.aux` (`\citation{}`, BibTeX).
#'
#' @author Ivan Jacob Agaloos Pesigan
#'
#' @param files Character vector.
#'   Paths of the documents without extension (`<folder>/<stem>`).
#' @return Returns the unique keys (character vector); `"*"` stands for
#'   `\nocite{*}`.
#'
#' @examples
#' \dontrun{
#' .LatexCleanKeys(files = file.path(tempdir(), "paper"))
#' }
#'
#' @keywords internal
#' @noRd
.LatexCleanKeys <- function(files) {
  keys <- character(length = 0L)
  for (file in files) {
    bcf <- paste0(file, ".bcf")
    if (file.exists(bcf)) {
      lines <- readLines(con = bcf, warn = FALSE, encoding = "UTF-8")
      found <- regmatches(
        x = lines,
        m = regexpr(
          pattern = "<bcf:citekey[^>]*>[^<]+</bcf:citekey>",
          text = lines
        )
      )
      keys <- c(
        keys,
        sub(
          pattern = "^<bcf:citekey[^>]*>([^<]+)<.*$",
          replacement = "\\1",
          x = found
        )
      )
    }
    aux <- paste0(file, ".aux")
    if (file.exists(aux)) {
      lines <- readLines(con = aux, warn = FALSE, encoding = "UTF-8")
      found <- regmatches(
        x = lines,
        m = regexpr(pattern = "^\\\\citation\\{[^}]*\\}", text = lines)
      )
      keys <- c(
        keys,
        trimws(
          x = unlist(
            x = strsplit(
              x = sub(
                pattern = "^\\\\citation\\{([^}]*)\\}$",
                replacement = "\\1",
                x = found
              ),
              split = ","
            )
          )
        )
      )
    }
  }
  unique(x = keys[nzchar(x = keys)])
}
