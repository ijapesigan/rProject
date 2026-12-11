#' Strip the Comments of a LaTeX Text
#'
#' Drops every comment: a line that holds only a comment is removed (TeX
#' reads it as nothing), and a trailing comment is cut after its `%`, which
#' stays (it still joins the line to the next). An escaped `\%`, a `%`
#' inside `\url{}` or `\href{}`, and the lines of verbatim environments
#' are kept. A note for the co-authors, a line that holds only a comment
#' starting with `NOTE` (`% NOTE (Ivan): ...`), is kept whole.
#'
#' @author Ivan Jacob Agaloos Pesigan
#'
#' @param lines Character vector.
#'   The lines of the LaTeX text.
#' @return Returns the lines without comments (character vector).
#'
#' @examples
#' \dontrun{
#' .LatexCleanComments(
#'   lines = c("% note", "% NOTE: kept", "a 50\\% b % note", "c")
#' )
#' }
#'
#' @keywords internal
#' @noRd
.LatexCleanComments <- function(lines) {
  verbatim <- "verbatim\\*?|Verbatim|lstlisting|minted|comment"
  inside <- FALSE
  keep <- rep(x = TRUE, times = length(x = lines))
  for (j in seq_along(along.with = lines)) {
    line <- lines[j]
    if (inside) {
      if (grepl(pattern = paste0("\\\\end\\{(", verbatim, ")\\}"), x = line)) {
        inside <- FALSE
      }
      next
    }
    # % not escaped: preceded by an even number of backslashes
    hits <- gregexpr(
      pattern = "(?<!\\\\)(\\\\\\\\)*%",
      text = line,
      perl = TRUE
    )[[1]]
    if (hits[1] != -1L) {
      percent <- as.integer(x = hits) +
        attr(x = hits, which = "match.length") - 1L
      urls <- gregexpr(
        pattern = "\\\\(url|href)\\{[^}]*\\}",
        text = line
      )[[1]]
      if (urls[1] != -1L) {
        url_start <- as.integer(x = urls)
        url_end <- url_start + attr(x = urls, which = "match.length") - 1L
        in_url <- vapply(
          X = percent,
          FUN = function(p) {
            any(p > url_start & p < url_end)
          },
          FUN.VALUE = logical(length = 1L)
        )
        percent <- percent[!in_url]
      }
      if (length(x = percent) > 0) {
        before <- substr(x = line, start = 1L, stop = percent[1] - 1L)
        if (grepl(pattern = "^[[:space:]]*$", x = before)) {
          keep[j] <- grepl(
            pattern = "^[[:space:]]*%[[:space:]]*NOTE([^A-Za-z]|$)",
            x = line
          )
        } else {
          lines[j] <- paste0(before, "%")
        }
      }
    }
    if (
      keep[j] &&
        grepl(
          pattern = paste0("\\\\begin\\{(", verbatim, ")\\}"),
          x = lines[j]
        ) &&
        !grepl(pattern = paste0("\\\\end\\{(", verbatim, ")\\}"), x = lines[j])
    ) {
      inside <- TRUE
    }
  }
  lines[keep]
}
