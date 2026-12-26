.BibCsl <- function(path) {
  # the APA citation style that rProject ships (inst/csl/apa.csl), copied
  # beside each bibliography, so that no render fetches it: vignettes/ and
  # .setup/quarto/bib/, where those folders exist; returns the copies
  csl <- system.file("csl", "apa.csl", package = "rProject")
  copies <- c(
    file.path(path, "vignettes", "apa.csl"),
    file.path(path, ".setup", "quarto", "bib", "apa.csl")
  )
  keep <- dir.exists(
    paths = c(
      file.path(path, "vignettes"),
      file.path(path, ".setup", "quarto")
    )
  ) & nzchar(x = csl)
  for (copy in copies[keep]) {
    dir.create(
      path = dirname(path = copy),
      showWarnings = FALSE,
      recursive = TRUE
    )
    file.copy(from = csl, to = copy, overwrite = TRUE)
  }
  copies[keep]
}
