.LatexWordCsl <- function() {
  # the APA citation style: the copy rProject ships (inst/csl/apa.csl),
  # then the one of TeX Live; empty when there is neither
  found <- system.file("csl", "apa.csl", package = "rProject")
  kpsewhich <- Sys.which(names = "kpsewhich")
  if (!nzchar(x = found) && nzchar(x = kpsewhich)) {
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
