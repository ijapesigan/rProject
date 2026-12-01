#' Compile a Clean LaTeX Copy and Check It
#'
#' Runs `latexmk -pdf` on one `.tex` in its folder, without the project's
#' `latexmkrc` (`-norc`), so a file that the folder lacks fails here
#' rather than at the reader's. Then reads the log.
#'
#' @author Ivan Jacob Agaloos Pesigan
#'
#' @param tex Character string.
#'   Path of the `.tex` file.
#' @return Returns the problems found in the log (character vector; empty
#'   when the PDF is complete): LaTeX errors, undefined citations or
#'   references, missing files.
#'
#' @examples
#' \dontrun{
#' .LatexCleanCompile(tex = file.path(tempdir(), "paper.tex"))
#' }
#'
#' @keywords internal
#' @noRd
.LatexCleanCompile <- function(tex) {
  if (!nzchar(x = Sys.which(names = "latexmk"))) {
    stop("LatexClean: latexmk not found.", call. = FALSE)
  }
  try(
    expr = system2(
      command = "latexmk",
      args = c(
        "-norc", "-cd", "-pdf", "-interaction=nonstopmode", "-halt-on-error",
        .ShellQuote(x = tex)
      ),
      stdout = FALSE,
      stderr = FALSE,
      env = "extra_mem_top=10000000"
    ),
    silent = TRUE
  )
  log <- sub(pattern = "\\.tex$", replacement = ".log", x = tex)
  pdf <- sub(pattern = "\\.tex$", replacement = ".pdf", x = tex)
  if (!file.exists(log)) {
    paste("no log:", basename(path = log))
  } else {
    lines <- readLines(con = log, warn = FALSE)
    problems <- c(
      grep(pattern = "^! ", x = lines, value = TRUE),
      grep(
        pattern = paste(
          "(Citation|Reference) .* undefined",
          "There were undefined",
          "File .* not found",
          sep = "|"
        ),
        x = lines,
        value = TRUE
      ),
      if (!file.exists(pdf)) {
        paste("no PDF:", basename(path = pdf))
      }
    )
    unique(x = trimws(x = problems))
  }
}
