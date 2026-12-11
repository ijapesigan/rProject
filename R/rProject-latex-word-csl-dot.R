.LatexWordCsl <- function() {
  # the APA citation style of TeX Live; empty when TeX does not have it
  kpsewhich <- Sys.which(names = "kpsewhich")
  found <- character(length = 0L)
  if (nzchar(x = kpsewhich)) {
    found <- suppressWarnings(
      expr = system2(
        command = unname(obj = kpsewhich),
        args = c("-format=tex", "apa.csl"),
        stdout = TRUE,
        stderr = FALSE
      )
    )
  }
  found[nzchar(x = found) & file.exists(found)]
}
