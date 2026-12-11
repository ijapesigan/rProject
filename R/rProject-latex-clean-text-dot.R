#' The Clean or Tracked Text of a Knitted LaTeX Document
#'
#' `view = "clean"`: drops the revision-support block (from
#' `% begin revision support` to `% end revision support`) and the lines
#' that redefine `\added`, `\deleted`, or `\replaced`, strips the comments,
#' writes the page numbers of a response letter (`.LatexCleanLetter()`),
#' accepts the tracked changes (`.LatexCleanResolve()`), with the added text
#' in blue (`\new{...}`, see `.LatexCleanBlue()`), and drops the
#' `changes`, `todonotes`, and `rproject-revision` packages and the
#' `\marginparwidth` setting. It stops if any markup is left, or if a
#' document with added text has a `\new` of its own.
#'
#' `view = "tracked"`: keeps the markup, switches the view to tracked
#' (`\revcleantrue` removed, `[clean]{rproject-revision}` to `[tracked]`),
#' strips the comments, and hides the `\todo` notes.
#'
#' @author Ivan Jacob Agaloos Pesigan
#'
#' @param text Character string.
#'   The knitted LaTeX text (one string).
#' @param view Character string.
#'   `"clean"` or `"tracked"`.
#' @return Returns the text (character string).
#'
#' @examples
#' \dontrun{
#' .LatexCleanText(text = "\\usepackage{changes}\na \\added{b}", view = "clean")
#' }
#'
#' @keywords internal
#' @noRd
.LatexCleanText <- function(text,
                            view = c("clean", "tracked")) {
  view <- match.arg(arg = view)
  redefine <- paste0(
    "(?m)^[ \t]*\\\\renewcommand",
    "\\{\\\\(added|deleted|replaced)\\}.*\n"
  )
  if (view == "clean") {
    text <- gsub(
      pattern = "(?s)% begin revision support.*?% end revision support[^\n]*\n",
      replacement = "",
      x = text,
      perl = TRUE
    )
    text <- gsub(pattern = redefine, replacement = "", x = text, perl = TRUE)
  } else {
    text <- gsub(
      pattern = "(?m)^[ \t]*\\\\revcleantrue[ \t]*\n",
      replacement = "",
      x = text,
      perl = TRUE
    )
    # the style file is copied next to the document: drop its folder
    text <- gsub(
      pattern = "\\{[^},]*/rproject-revision\\}",
      replacement = "{rproject-revision}",
      x = text
    )
    text <- gsub(
      pattern = "\\[clean\\]\\{rproject-revision\\}",
      replacement = "[tracked]{rproject-revision}",
      x = text
    )
    if (!grepl(pattern = "\\ifrevclean", x = text, fixed = TRUE)) {
      text <- gsub(pattern = redefine, replacement = "", x = text, perl = TRUE)
    }
  }
  lines <- .LatexCleanComments(
    lines = strsplit(x = text, split = "\n", fixed = TRUE)[[1]]
  )
  text <- paste(lines, collapse = "\n")
  if (view == "tracked") {
    sub(
      pattern = "\\begin{document}",
      replacement = paste0(
        "\\makeatletter\\@ifpackageloaded{todonotes}",
        "{\\renewcommand{\\todo}[2][]{\\@bsphack\\@esphack}}{}\\makeatother\n",
        "\\begin{document}"
      ),
      x = text,
      fixed = TRUE
    )
  } else {
    text <- .LatexCleanLetter(text = text)
    own <- grepl(pattern = "\\\\new(?![A-Za-z@])", x = text, perl = TRUE)
    black <- .LatexCleanResolve(text = text)
    text <- .LatexCleanResolve(text = text, blue = TRUE)
    if (!identical(x = text, y = black)) {
      if (own) {
        stop(
          paste0(
            "LatexClean: the document has a command \\new, which the clean",
            " copy uses for added text: rename it."
          ),
          call. = FALSE
        )
      }
      text <- sub(
        pattern = "\\begin{document}",
        replacement = paste0(.LatexCleanBlue(), "\\begin{document}"),
        x = text,
        fixed = TRUE
      )
    }
    # \usepackage[...]{a, changes, b}: drop the revision packages
    drop <- c("changes", "todonotes", "rproject-revision")
    calls <- gregexpr(
      pattern = "\\\\usepackage(\\[[^]]*\\])?\\{[^}]*\\}[ \t]*\n?",
      text = text
    )
    regmatches(x = text, m = calls) <- list(
      vapply(
        X = regmatches(x = text, m = calls)[[1]],
        FUN = function(call) {
          names <- trimws(
            x = strsplit(
              x = sub(
                pattern = "^[^{]*\\{([^}]*)\\}.*$",
                replacement = "\\1",
                x = gsub(pattern = "\n", replacement = "", x = call)
              ),
              split = ","
            )[[1]]
          )
          kept <- names[!(basename(path = names) %in% drop)]
          if (length(x = kept) == length(x = names)) {
            call
          } else if (length(x = kept) == 0) {
            ""
          } else {
            sub(
              pattern = "\\{[^}]*\\}",
              replacement = paste0("{", paste(kept, collapse = ", "), "}"),
              x = call
            )
          }
        },
        FUN.VALUE = character(length = 1L),
        USE.NAMES = FALSE
      )
    )
    text <- gsub(
      pattern = paste0(
        "\\\\setlength[ \t]*\\{?\\\\marginparwidth\\}?",
        "[ \t]*\\{[^}]*\\}[ \t]*\n?"
      ),
      replacement = "",
      x = text
    )
    text <- gsub(
      pattern = "\n[ \t]*\n([ \t]*\n)+",
      replacement = "\n\n",
      x = text
    )
    left <- regmatches(
      x = text,
      m = gregexpr(
        pattern = paste0(
          "\\\\(added|deleted|replaced|highlight|todo|revlabel|",
          "listofchanges|definechangesauthor)(?![A-Za-z@])"
        ),
        text = text,
        perl = TRUE
      )
    )[[1]]
    if (length(x = left) > 0) {
      stop(
        paste0(
          "LatexClean: markup left after resolving: ",
          paste(unique(x = left), collapse = ", ")
        ),
        call. = FALSE
      )
    }
    text
  }
}
