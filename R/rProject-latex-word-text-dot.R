#' The LaTeX Text That Pandoc Converts to Word
#'
#' Rewrites the clean LaTeX text so that the Word copy keeps what pandoc
#' drops: the title page (`.LatexWordTitle()`), the numbers, titles, and
#' notes of tables and figures (`.LatexWordFloats()`), equation numbers
#' (`.LatexWordEquations()`), the numbers of cross-references, and the place
#' of the reference list.
#'
#' @author Ivan Jacob Agaloos Pesigan
#'
#' @param text Character string.
#'   The clean LaTeX text (one string).
#' @param labels Named character vector.
#'   Output of `.LatexWordLabels()`.
#' @return Returns the text (character string). The attribute `missing` holds
#'   the cross-references without a number (`??` in the text).
#'
#' @examples
#' \dontrun{
#' .LatexWordText(text = "Table~\\ref{tab:a}", labels = c("tab:a" = "1"))
#' }
#'
#' @keywords internal
#' @noRd
.LatexWordText <- function(text,
                           labels) {
  missing <- character(length = 0L)
  number <- function(key) {
    value <- unname(obj = labels[key])
    if (is.na(x = value)) {
      missing <<- c(missing, key)
      value <- "??"
    }
    value
  }
  # a letterhead placed on the page
  text <- gsub(
    pattern = "(?s)\\\\begin\\{picture\\}.*?\\\\end\\{picture\\}",
    replacement = "",
    x = text,
    perl = TRUE
  )
  text <- .LatexWordReplace(
    text = text,
    command = "AtBeginShipoutFirst",
    fun = function(args) {
      ""
    }
  )
  # pandoc writes \today as YYYY-MM-DD
  text <- gsub(
    pattern = "\\\\today\\b",
    replacement = sub(
      pattern = " 0",
      replacement = " ",
      x = format(x = Sys.Date(), format = "%B %d, %Y")
    ),
    x = text
  )
  text <- .LatexWordTitle(text = text)
  text <- .LatexWordFloats(text = text, labels = labels)
  text <- .LatexWordEquations(text = text, labels = labels)
  text <- .LatexWordReplace(
    text = text,
    command = "ref",
    fun = function(args) {
      number(key = args[1])
    }
  )
  text <- .LatexWordReplace(
    text = text,
    command = "eqref",
    fun = function(args) {
      paste0("(", number(key = args[1]), ")")
    }
  )
  # word.lua puts the reference list in the place of this paragraph
  text <- .LatexWordReplace(
    text = text,
    command = "printbibliography",
    fun = function(args) {
      "\n\n\\section*{References}\n\nWORDREFERENCES\n\n"
    },
    n = 0L
  )
  attr(x = text, which = "missing") <- unique(x = missing)
  text
}
