#' Compile Output of `LatexKnit`
#'
#' Knits and compiles every document. A response letter (a document that
#' loads `rproject-revision` with the option `letter`) takes its page
#' numbers from the manuscript's last compilation, so each letter whose
#' pages differ from the new ones is then knitted and compiled once more:
#' one `make latex` is enough, also after `make clean`. A `\pg` or `\pp`
#' key that still has no page (no `\revlabel` with that name) gives a
#' warning that names it; [LatexClean()] stops on it.
#'
#' @author Ivan Jacob Agaloos Pesigan
#'
#' @inheritParams LatexCompile
#' @inheritParams Bib
#' @return Called for its side effects; the value is not meaningful.
#' @examples
#' \dontrun{
#' LatexMake(path = getwd())
#' }
#' @export
LatexMake <- function(path,
                      clean = FALSE) {
  latex <- file.path(
    path,
    ".setup",
    "latex"
  )
  if (
    file.exists(
      latex
    )
  ) {
    bib <- file.path(
      latex,
      "bib",
      "bib.bib"
    )
    if (!file.exists(bib)) {
      Bib(
        path = path,
        bib_lib = FALSE
      )
    }
    # not in try(): an error in a chunk (a failing test) must stop make
    LatexKnit(
      path = path
    )
    try(
      expr = LatexTikzCompile(
        path = path,
        clean = clean
      )
    )
    # not in try(): a failed PDF must stop make latex in CI
    LatexCompile(
      path = path,
      clean = clean
    )
    .LatexMakeLetters(
      path = path,
      clean = clean
    )
  } else {
    message(
      paste(
        latex,
        "does not exist."
      )
    )
  }
}
