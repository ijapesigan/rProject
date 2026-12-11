.LatexWordEquations <- function(text,
                                labels) {
  # write the number of each labeled equation at the end of its row, since
  # Word gets no equation numbers from pandoc
  pattern <- paste0(
    "(?s)\\\\begin\\{(equation|align|gather|multline|eqnarray)\\}",
    ".*?\\\\end\\{\\1\\}"
  )
  matches <- gregexpr(pattern = pattern, text = text, perl = TRUE)
  one <- function(math) {
    repeat {
      found <- .LatexWordArgs(text = math, command = "label")
      if (is.null(x = found)) {
        break
      }
      before <- substr(x = math, start = 1L, stop = found$start - 1L)
      after <- substring(text = math, first = found$end + 1L)
      # the row ends at the first \\ that is not in an inner environment, or
      # at the \end of the equation
      tokens <- gregexpr(
        pattern = "\\\\begin\\{|\\\\end\\{|\\\\\\\\",
        text = after
      )
      token <- regmatches(x = after, m = tokens)[[1]]
      depth <- cumsum(
        x = (token == "\\begin{") - (token == "\\end{")
      )
      last <- which(
        x = depth < 0L | (token == "\\\\" & depth == 0L)
      )[1]
      at <- tokens[[1]][last]
      number <- unname(obj = labels[found$args[1]])
      math <- paste0(
        before,
        sub(
          pattern = "[[:space:]]+$",
          replacement = "",
          x = substr(x = after, start = 1L, stop = at - 1L)
        ),
        if (!is.na(x = number)) {
          paste0(" \\qquad (", number, ")")
        },
        "\n",
        substring(text = after, first = at)
      )
    }
    math
  }
  regmatches(x = text, m = matches) <- list(
    vapply(
      X = regmatches(x = text, m = matches)[[1]],
      FUN = one,
      FUN.VALUE = character(length = 1L),
      USE.NAMES = FALSE
    )
  )
  text
}
