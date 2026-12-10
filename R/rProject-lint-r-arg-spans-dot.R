.LintRArgSpans <- function(data) {
  # the calls and function definitions whose parentheses span lines and
  # break the rule "one argument per line": where each starts, its name,
  # and the line breaks (line, column after which to break) that fix it
  if (is.null(x = data)) {
    list()
  } else {
    code <- data[data$token != "COMMENT", , drop = FALSE]
    kids <- split(
      x = seq_len(length.out = nrow(x = code)),
      f = factor(
        x = code$parent,
        levels = unique(x = code$parent)
      )
    )
    kids <- lapply(
      X = kids,
      FUN = function(rows) {
        rows[order(code$line1[rows], code$col1[rows])]
      }
    )
    opens <- which(x = code$token == "'('")
    opens <- opens[order(code$line1[opens], code$col1[opens])]
    spans <- lapply(
      X = opens,
      FUN = function(open) {
        .LintRArgSpan(
          code = code,
          kids = kids,
          open = open
        )
      }
    )
    spans[!vapply(
      X = spans,
      FUN = is.null,
      FUN.VALUE = logical(length = 1)
    )]
  }
}
