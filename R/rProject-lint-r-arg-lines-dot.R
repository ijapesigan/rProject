.LintRArgLines <- function(path,
                           code = .LintRCode(path = path)) {
  # one argument per line: a call or a function definition that does not
  # fit on one line puts each argument (formal) on its own line;
  # make style (.StyleArgLines()) fixes the .R files
  level <- .LintLevel(path = path)
  .LintBind(
    rows = lapply(
      X = code,
      FUN = function(item) {
        spans <- .LintRArgSpans(data = item$data)
        if (length(x = spans) == 0L) {
          NULL
        } else {
          .LintRow(
            file = rep(
              x = item$file,
              times = length(x = spans)
            ),
            line = vapply(
              X = spans,
              FUN = `[[`,
              FUN.VALUE = integer(length = 1),
              "line"
            ),
            rule = "arg-lines",
            message = vapply(
              X = spans,
              FUN = function(span) {
                paste0(
                  span$name,
                  "(): one argument per line (make style fixes .R files)"
                )
              },
              FUN.VALUE = character(length = 1)
            ),
            level = level
          )
        }
      }
    )
  )
}
