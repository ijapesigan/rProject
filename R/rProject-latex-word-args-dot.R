.LatexWordArgs <- function(text,
                           command,
                           n = 1L,
                           from = 1L) {
  # the first \command in text at or after `from`, with its optional argument
  # and its n braced arguments; NULL when it is not there. Returns start and
  # end (positions in text), optional (NA without one), and args
  found <- regexpr(
    pattern = paste0("\\\\", command, "(?![A-Za-z@])"),
    text = substring(text = text, first = from),
    perl = TRUE
  )
  out <- NULL
  if (found != -1L) {
    start <- as.integer(x = found) + from - 1L
    chars <- strsplit(x = text, split = "")[[1]]
    size <- length(x = chars)
    skip <- function(i) {
      while (i <= size && chars[i] %in% c(" ", "\t", "\n", "*")) {
        i <- i + 1L
      }
      i
    }
    inner <- function(from,
                      to) {
      substr(x = text, start = from + 1L, stop = to - 1L)
    }
    i <- skip(i = start + attr(x = found, which = "match.length"))
    end <- start + attr(x = found, which = "match.length") - 1L
    optional <- NA_character_
    if (i <= size && chars[i] == "[") {
      end <- .LatexCleanGroup(
        chars = chars,
        start = i,
        open = "[",
        close = "]"
      )
      optional <- inner(from = i, to = end)
      i <- skip(i = end + 1L)
    }
    args <- character(length = 0L)
    while (length(x = args) < n && i <= size && chars[i] == "{") {
      end <- .LatexCleanGroup(chars = chars, start = i)
      args <- c(args, inner(from = i, to = end))
      i <- skip(i = end + 1L)
    }
    out <- list(start = start, end = end, optional = optional, args = args)
  }
  out
}
