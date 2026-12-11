#' Inline the Inputs of a LaTeX Text
#'
#' Replaces each `\input{file}` and `\include{file}` whose file is in the
#' project (`.LatexCleanFind()`) with the file's text, so the clean copy is
#' one `.tex` file; `\include` gets its `\clearpage` before and after.
#' Inputs of the TeX distribution are left as they are.
#' Nested inputs are inlined to a depth of ten. Of a standalone document
#' (a TikZ figure with its own `\documentclass`) only the body is inlined,
#' as the `standalone` package does.
#'
#' @author Ivan Jacob Agaloos Pesigan
#'
#' @param text Character string.
#'   The LaTeX text (one string).
#' @inheritParams .LatexCleanFind
#' @param depth Integer.
#'   The current depth (internal).
#' @return Returns the text (character string).
#'
#' @examples
#' \dontrun{
#' .LatexCleanInputs(
#'   text = "\\input{preamble/extra}",
#'   path = getwd(),
#'   files = list.files(path = ".setup", recursive = TRUE)
#' )
#' }
#'
#' @keywords internal
#' @noRd
.LatexCleanInputs <- function(text,
                              path,
                              files,
                              depth = 0L) {
  calls <- gregexpr(
    pattern = "\\\\(input|include)\\{[^}]*\\}",
    text = text
  )
  if (calls[[1]][1] == -1L || depth >= 10L) {
    text
  } else {
    regmatches(x = text, m = calls) <- list(
      vapply(
        X = regmatches(x = text, m = calls)[[1]],
        FUN = function(call) {
          name <- sub(
            pattern = "^\\\\(input|include)\\{([^}]*)\\}$",
            replacement = "\\2",
            x = call
          )
          found <- .LatexCleanFind(
            name = name,
            path = path,
            files = files,
            ext = ".tex"
          )
          if (is.na(x = found)) {
            call
          } else {
            inner <- paste(
              readLines(con = found, warn = FALSE, encoding = "UTF-8"),
              collapse = "\n"
            )
            # a standalone document: only its body, as the package does
            if (
              grepl(
                pattern = "(?m)^[^%\n]*\\\\documentclass",
                x = inner,
                perl = TRUE
              )
            ) {
              inner <- sub(
                pattern = paste0(
                  "(?s)^.*?\\\\begin\\{document\\}[ \t]*\n?",
                  "(.*)\\\\end\\{document\\}.*$"
                ),
                replacement = "\\1",
                x = inner,
                perl = TRUE
              )
            }
            inner <- .LatexCleanInputs(
              text = inner,
              path = path,
              files = files,
              depth = depth + 1L
            )
            if (startsWith(x = call, prefix = "\\include")) {
              paste0("\\clearpage\n", inner, "\n\\clearpage")
            } else {
              inner
            }
          }
        },
        FUN.VALUE = character(length = 1L),
        USE.NAMES = FALSE
      )
    )
    text
  }
}
