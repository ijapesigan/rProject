.LintTexRevision <- function(path) {
  # a citation or a footnote in deleted text (\deleted, the old side of
  # \replaced): the tracked PDF of make latexclean may stop on it, with
  # an error that points elsewhere (\maketitle)
  .LintBind(
    rows = lapply(
      X = .LintTexSources(path = path, preamble = FALSE),
      FUN = function(file) {
        hit <- .LintTexRevisionFind(
          lines = .LintRead(path = path, file = file)
        )
        .LintRow(
          file = rep(x = file, times = length(x = hit)),
          line = hit,
          rule = "tex-revision",
          message = paste(
            "a citation or \\footnote in \\deleted or in the old side of",
            "\\replaced can stop the tracked PDF: take it out of that text"
          )
        )
      }
    )
  )
}
