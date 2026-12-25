.LintTexRevisionFind <- function(lines) {
  # the line numbers of a citation command or a \footnote in the text of a
  # \deleted{...} or in the old side of a \replaced{new}{old}: the tracked
  # view strikes that text out, which such commands may not survive. The
  # braces are matched (.LatexCleanGroup()), since the text often covers
  # several lines; a command whose braces cannot be read is skipped
  text <- paste(.LintTexStrip(lines = lines), collapse = "\n")
  starts <- gregexpr(
    pattern = "\\\\(deleted|replaced)(?![A-Za-z@])",
    text = text,
    perl = TRUE
  )[[1]]
  out <- integer(length = 0L)
  if (starts[1] > 0) {
    chars <- strsplit(x = text, split = "", fixed = TRUE)[[1]]
    n <- length(x = chars)
    newlines <- cumsum(x = chars == "\n")
    lengths <- attr(x = starts, which = "match.length")
    skip <- function(i) {
      while (i <= n && chars[i] %in% c(" ", "\t", "\n")) {
        i <- i + 1L
      }
      i
    }
    for (k in seq_along(along.with = starts)) {
      found <- tryCatch(
        expr = {
          replaced <- lengths[k] == nchar(x = "\\replaced")
          i <- skip(i = starts[k] + lengths[k])
          if (i <= n && chars[i] == "[") {
            i <- skip(
              i = .LatexCleanGroup(
                chars = chars,
                start = i,
                open = "[",
                close = "]"
              ) + 1L
            )
          }
          end <- .LatexCleanGroup(chars = chars, start = i)
          if (replaced) {
            i <- skip(i = end + 1L)
            end <- .LatexCleanGroup(chars = chars, start = i)
          }
          hits <- gregexpr(
            pattern = "\\\\([A-Za-z]*[Cc]ite[A-Za-z]*|footnote)(?![A-Za-z@])",
            text = paste(chars[i:end], collapse = ""),
            perl = TRUE
          )[[1]]
          if (hits[1] > 0) {
            1L + newlines[i + hits - 1L]
          } else {
            integer(length = 0L)
          }
        },
        error = function(e) {
          integer(length = 0L)
        }
      )
      out <- c(out, found)
    }
  }
  as.integer(x = sort(x = unique(x = out)))
}
