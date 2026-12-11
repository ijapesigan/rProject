#' Accept the Tracked Changes in a LaTeX Text
#'
#' Resolves the markup of the `changes` package, `todonotes`, and the
#' revision anchors: `\added{new}` and `\highlight{text}` keep their text,
#' `\replaced{new}{old}` keeps the new text, and `\deleted{old}`,
#' `\comment{...}`, `\todo{...}`, `\revlabel{key}`,
#' `\definechangesauthor{...}`, `\listofchanges`, and the settings
#' of the markup (`\setdeletedmarkup{...}` and the like) are dropped.
#' Optional arguments (`[...]`) are dropped, and the kept text is resolved
#' in turn (a `\todo` inside `\added` is dropped too).
#' With `blue = TRUE`, the kept text of `\added` and `\replaced` is written
#' as `\new{text}` (`.LatexCleanBlue()` defines it), once for nested changes.
#' Comments must be stripped first (`.LatexCleanComments()`).
#'
#' @author Ivan Jacob Agaloos Pesigan
#'
#' @param text Character string.
#'   The LaTeX text (one string).
#' @param blue Logical.
#'   If `TRUE`, mark the kept text of `\added` and `\replaced` with `\new`.
#' @return Returns the resolved text (character string).
#'
#' @examples
#' \dontrun{
#' .LatexCleanResolve(text = "a \\added{b} \\replaced{c}{d}\\deleted{e}")
#' }
#'
#' @keywords internal
#' @noRd
.LatexCleanResolve <- function(text,
                               blue = FALSE) {
  # TRUE: the argument is kept; FALSE: dropped
  spec <- list(
    added = TRUE,
    deleted = FALSE,
    replaced = c(TRUE, FALSE),
    highlight = TRUE,
    comment = FALSE,
    todo = FALSE,
    revlabel = FALSE,
    definechangesauthor = FALSE,
    setaddedmarkup = FALSE,
    setdeletedmarkup = FALSE,
    sethighlightmarkup = FALSE,
    setcommentmarkup = FALSE,
    setauthormarkup = FALSE,
    listofchanges = logical(length = 0L)
  )
  matches <- gregexpr(
    pattern = paste0(
      "\\\\(",
      paste(names(x = spec), collapse = "|"),
      ")(?![A-Za-z@])"
    ),
    text = text,
    perl = TRUE
  )[[1]]
  if (matches[1] == -1L) {
    text
  } else {
    chars <- strsplit(x = text, split = "")[[1]]
    n <- length(x = chars)
    starts <- as.integer(x = matches)
    lengths <- attr(x = matches, which = "match.length")
    skip <- function(i) {
      while (i <= n && chars[i] %in% c(" ", "\t", "\n")) {
        i <- i + 1L
      }
      i
    }
    piece <- function(from, to) {
      if (to < from) {
        ""
      } else {
        paste(chars[from:to], collapse = "")
      }
    }
    out <- character(length = 0L)
    pos <- 1L
    for (k in seq_along(along.with = starts)) {
      start <- starts[k]
      if (start < pos) {
        next
      }
      name <- substr(
        x = text,
        start = start + 1L,
        stop = start + lengths[k] - 1L
      )
      out <- c(out, piece(from = pos, to = start - 1L))
      i <- skip(i = start + lengths[k])
      if (i <= n && chars[i] == "[") {
        end <- .LatexCleanGroup(
          chars = chars,
          start = i,
          open = "[",
          close = "]"
        )
        i <- skip(i = end + 1L)
      }
      for (keep in spec[[name]]) {
        i <- skip(i = i)
        end <- .LatexCleanGroup(chars = chars, start = i)
        if (keep) {
          mark <- blue && name %in% c("added", "replaced")
          kept <- .LatexCleanResolve(
            text = piece(from = i + 1L, to = end - 1L),
            blue = blue && !mark
          )
          if (mark && nzchar(x = trimws(x = kept))) {
            kept <- paste0("\\new{", kept, "}")
          }
          out <- c(out, kept)
        }
        i <- end + 1L
      }
      pos <- i
    }
    paste(c(out, piece(from = pos, to = n)), collapse = "")
  }
}
