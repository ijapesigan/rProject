#' Page Numbers in the Clean Copy of a Response Letter
#'
#' The clean copy drops the `rproject-revision` package, which defines the
#' page macros of a response letter. `\pg{key}` becomes the page number and
#' `\pp{key}` becomes `p.~` and the page number, from the definitions that
#' `.RevisionPagesTex()` wrote in the letter (`??` for a key without a page),
#' and the definitions are dropped. A document that does not load the package
#' with the option `letter` is not changed.
#'
#' @author Ivan Jacob Agaloos Pesigan
#'
#' @param text Character string.
#'   The knitted LaTeX text (one string), without comments.
#' @return Returns the text (character string).
#'
#' @examples
#' \dontrun{
#' .LatexCleanLetter(text = "a \\pp{key}")
#' }
#'
#' @keywords internal
#' @noRd
.LatexCleanLetter <- function(text) {
  letter <- grepl(
    pattern = paste0(
      "\\\\usepackage\\[[^]]*\\bletter\\b[^]]*\\]",
      "\\{[^}]*rproject-revision\\}"
    ),
    x = text
  )
  if (letter) {
    define <- "\\\\@namedef\\{revpage@([^}]+)\\}\\{([^}]*)\\}[ \t]*\n?"
    found <- regmatches(
      x = text,
      m = gregexpr(pattern = define, text = text)
    )[[1]]
    pages <- stats::setNames(
      object = sub(pattern = define, replacement = "\\2", x = found),
      nm = sub(pattern = define, replacement = "\\1", x = found)
    )
    text <- gsub(pattern = define, replacement = "", x = text)
    text <- gsub(
      pattern = paste0(
        "\\\\makeatletter[ \t]*\n",
        "\\\\def\\\\revview\\{([^}]*)\\}[ \t]*\n",
        "\\\\makeatother"
      ),
      replacement = "\\\\def\\\\revview{\\1}",
      x = text
    )
    # the key is letters, digits, and : . _ -, so a definition of the macros
    # themselves (\pg{#1}) is not a citation
    cites <- gregexpr(
      pattern = "\\\\p[pg]\\{[A-Za-z0-9:._-]+\\}",
      text = text
    )
    regmatches(x = text, m = cites) <- lapply(
      X = regmatches(x = text, m = cites),
      FUN = function(cite) {
        page <- unname(
          obj = pages[
            gsub(pattern = "^\\\\p[pg]\\{|\\}$", replacement = "", x = cite)
          ]
        )
        page[is.na(x = page)] <- "??"
        paste0(
          ifelse(
            test = startsWith(x = cite, prefix = "\\pp"),
            yes = "p.~",
            no = ""
          ),
          page
        )
      }
    )
  }
  text
}
