.LintRArgBreaks <- function(code,
                            open,
                            close,
                            inner,
                            name) {
  # the line breaks a call or a definition that spans lines needs:
  # after a comma followed by an argument on its line, and, in a call of
  # two or more arguments, after "(" and before ")" (one argument may hug
  # the parentheses); the unnamed arguments of c() may share a line
  # inner is in the order of the code
  is_comma <- code$token[inner] == "','"
  commas <- inner[is_comma]
  args <- inner[!is_comma]
  named <- any(code$token[inner] %in% c("EQ_SUB", "EQ_FORMALS"))
  # a break: its line, the column after which it goes, and the indent of
  # the new line (formals align after "function("; styler sets the rest)
  rows <- matrix(
    data = integer(length = 0L),
    ncol = 3L
  )
  indent <- ifelse(
    test = name == "function",
    yes = code$col2[open],
    no = 0L
  )
  if (!(name == "c" && !named)) {
    for (k in which(x = is_comma)) {
      comma <- inner[k]
      after <- inner[seq_along(along.with = inner) > k & !is_comma]
      if (
        length(x = after) > 0L &&
          code$line1[after[1]] == code$line1[comma]
      ) {
        rows <- rbind(
          rows,
          c(
            code$line1[comma],
            code$col2[comma],
            indent
          )
        )
      }
    }
  }
  if (name != "function" && length(x = commas) > 0L) {
    if (code$line1[args[1]] == code$line1[open]) {
      rows <- rbind(
        rows,
        c(
          code$line1[open],
          code$col2[open],
          0L
        )
      )
    }
    if (max(code$line2[args]) == code$line1[close]) {
      rows <- rbind(
        rows,
        c(
          code$line1[close],
          code$col1[close] - 1L,
          0L
        )
      )
    }
  }
  if (nrow(x = rows) == 0L) {
    NULL
  } else {
    list(
      name = name,
      line = code$line1[open],
      breaks = rows
    )
  }
}
