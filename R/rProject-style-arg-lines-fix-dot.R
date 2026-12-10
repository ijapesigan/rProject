.StyleArgLinesFix <- function(lines) {
  # the lines of one R file with the breaks of .LintRArgSpans() applied,
  # from the last to the first, so that earlier positions stay valid
  spans <- .LintRArgSpans(data = .LintRParse(lines = lines))
  plain <- !grepl(
    pattern = "\t",
    x = lines,
    fixed = TRUE
  ) & !grepl(
    pattern = "[^ -~]",
    x = lines,
    useBytes = TRUE
  )
  # a call with a break on such a line is left whole
  spans <- spans[vapply(
    X = spans,
    FUN = function(span) {
      all(plain[span$breaks[, 1]])
    },
    FUN.VALUE = logical(length = 1)
  )]
  breaks <- do.call(
    what = rbind,
    args = c(
      list(
        matrix(
          data = integer(length = 0L),
          ncol = 3L
        )
      ),
      lapply(
        X = spans,
        FUN = `[[`,
        "breaks"
      )
    )
  )
  breaks <- unique(x = breaks)
  breaks <- breaks[order(-breaks[, 1], -breaks[, 2]), , drop = FALSE]
  for (k in seq_len(length.out = nrow(x = breaks))) {
    at <- breaks[k, 1]
    col <- breaks[k, 2]
    text <- lines[at]
    left <- sub(
      pattern = "[ ]+$",
      replacement = "",
      x = substr(
        x = text,
        start = 1L,
        stop = col
      )
    )
    right <- paste0(
      strrep(
        x = " ",
        times = breaks[k, 3]
      ),
      sub(
        pattern = "^[ ]+",
        replacement = "",
        x = substr(
          x = text,
          start = col + 1L,
          stop = nchar(x = text)
        )
      )
    )
    lines <- c(
      lines[seq_len(length.out = at - 1L)],
      left,
      right,
      lines[-seq_len(length.out = at)]
    )
  }
  lines
}
