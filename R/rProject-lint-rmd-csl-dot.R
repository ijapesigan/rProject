.LintRmdCsl <- function(path) {
  # a `csl:` or `bibliography:` that is a URL is fetched at every render:
  # a server error then fails the build (the "Source Code" run of rProject
  # 0.0.151); Bib() writes apa.csl beside each bibliography
  files <- .LintList(
    path = path,
    pattern = "\\.(Rmd|qmd)$|\\.Rmd\\.orig$|(^|/)_quarto\\.yml$"
  )
  .LintBind(
    rows = lapply(
      X = files,
      FUN = function(file) {
        lines <- .LintRead(path = path, file = file)
        bad <- grep(
          pattern = "^(csl|bibliography):\\s*[\"']?https?://",
          x = lines
        )
        .LintRow(
          file = rep(x = file, times = length(x = bad)),
          line = bad,
          rule = "csl-remote",
          message = paste(
            "a URL is fetched at every render: use a local file",
            "(csl: apa.csl; make conform FIX=TRUE)"
          )
        )
      }
    )
  )
}
