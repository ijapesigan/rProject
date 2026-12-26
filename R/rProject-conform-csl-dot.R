.ConformCsl <- function(path) {
  # a `csl:` that is a URL is fetched at every render. Where Bib() writes
  # apa.csl (vignettes, their sources, the README, _quarto.yml) and the URL
  # is the APA style, the line is rewritten (fix); any other one is for the
  # user to decide
  files <- .LintList(
    path = path,
    pattern = "\\.(Rmd|qmd)$|\\.Rmd\\.orig$|(^|/)_quarto\\.yml$"
  )
  remote <- vapply(
    X = files,
    FUN = function(file) {
      lines <- .LintRead(path = path, file = file)
      url <- grep(
        pattern = "^csl:\\s*[\"']?https?://",
        x = lines,
        value = TRUE
      )
      ifelse(test = length(x = url) > 0L, yes = url[1], no = "")
    },
    FUN.VALUE = character(length = 1),
    USE.NAMES = FALSE
  )
  files <- files[nzchar(x = remote)]
  remote <- remote[nzchar(x = remote)]
  fixable <- !is.na(x = .ConformCslLocal(file = files)) &
    grepl(pattern = "/apa\\.csl[\"']?\\s*$", x = remote)
  .ConformRow(
    rule = "csl-remote",
    class = ifelse(test = fixable, yes = "fix", no = "decide"),
    file = files,
    message = ifelse(
      test = fixable,
      yes = "csl: is a URL, fetched at every render: use the local apa.csl",
      no = "csl: is a URL, fetched at every render: use a local file"
    ),
    fix = ifelse(test = fixable, yes = "csl", no = "")
  )
}
