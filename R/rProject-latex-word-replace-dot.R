.LatexWordReplace <- function(text,
                              command,
                              fun,
                              n = 1L) {
  # replace every \command[optional]{...} (n braced arguments) with
  # fun(args); a \command with fewer arguments is left as it is
  from <- 1L
  repeat {
    found <- .LatexWordArgs(
      text = text,
      command = command,
      n = n,
      from = from
    )
    if (is.null(x = found)) {
      break
    }
    if (length(x = found$args) < n) {
      from <- found$end + 1L
    } else {
      new <- fun(found$args)
      text <- paste0(
        substr(x = text, start = 1L, stop = found$start - 1L),
        new,
        substring(text = text, first = found$end + 1L)
      )
      from <- found$start + nchar(x = new)
    }
  }
  text
}
