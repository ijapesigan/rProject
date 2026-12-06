.ConformLinked <- function(file) {
  # files that Overleaf links (refresh the link, never upload): the
  # bibliographies; the copies in .setup/r-dependencies/ are regular files
  file %in% c(
    ".setup/latex/bib/bib.bib",
    ".setup/quarto/bib/quarto.bib",
    "vignettes/vignettes.bib"
  )
}
