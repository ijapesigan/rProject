.ConformCslLocal <- function(file) {
  # the local `csl:` of a file, relative to where it is rendered: beside
  # vignettes.bib for a vignette, its source, and the README; from the
  # project root for _quarto.yml; NA where Bib() writes no apa.csl
  out <- rep(x = NA_character_, times = length(x = file))
  beside <- grepl(
    pattern = paste0(
      "^vignettes/[^/]+\\.Rmd$|^\\.setup/vignettes/[^/]+\\.Rmd\\.orig$|",
      "^\\.setup/readme/README\\.Rmd$"
    ),
    x = file
  )
  out[beside] <- "apa.csl"
  out[file == ".setup/quarto/_quarto.yml"] <- ".setup/quarto/bib/apa.csl"
  out
}
