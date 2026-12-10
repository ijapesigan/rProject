.LintRArgSpan <- function(code,
                          kids,
                          open) {
  # one "(" of .LintRArgSpans(): NULL unless it opens a call or a function
  # definition that spans lines and breaks the rule
  siblings <- kids[[as.character(x = code$parent[open])]]
  first <- code$token[siblings[1]]
  is_fun <- first %in% c("FUNCTION", "'\\\\'")
  at <- which(x = siblings == open)
  # siblings are in the order of the code: compare their positions
  close <- which(x = code$token[siblings] == "')'")
  close <- close[close > at]
  if (
    at == 1L ||
      !(first %in% c("expr", "FUNCTION", "'\\\\'")) ||
      length(x = close) == 0L
  ) {
    NULL
  } else {
    position <- seq_along(along.with = siblings)
    inner <- siblings[position > at & position < close[1]]
    close <- siblings[close[1]]
    if (code$line1[open] == code$line1[close] || length(x = inner) == 0L) {
      NULL
    } else {
      .LintRArgBreaks(
        code = code,
        open = open,
        close = close,
        inner = inner,
        name = ifelse(
          test = is_fun,
          yes = "function",
          no = .LintRArgName(
            code = code,
            kids = kids,
            head = siblings[1]
          )
        )
      )
    }
  }
}
