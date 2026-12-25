.DataRun <- function(dir,
                     clean) {
  # one stage folder (data-process or data-analysis): with clean, remove
  # the generated files (everything in results/, and *.Rds outside it),
  # then source every .R script. A folder named not-run/, at any depth, is
  # left alone: its scripts are not sourced and its files are not removed.
  # A .gitignore is never removed (it keeps an empty results/ in git).
  files <- list.files(
    path = dir,
    all.files = TRUE,
    recursive = TRUE
  )
  not_run <- grepl(pattern = "(^|/)not-run/", x = files)
  if (clean) {
    generated <- grepl(pattern = "(^|/)results/", x = files) |
      grepl(pattern = "\\.Rds$", x = files)
    old <- files[
      generated & !not_run & basename(path = files) != ".gitignore"
    ]
    if (length(x = old) > 0) {
      unlink(x = file.path(dir, old))
    }
  }
  script <- grepl(pattern = "\\.R$", x = files)
  left_out <- sum(script & not_run)
  if (left_out > 0) {
    message(
      paste0(
        basename(path = dir),
        ": ",
        left_out,
        " script(s) in not-run/ left out"
      )
    )
  }
  x <- file.path(dir, files[script & !not_run])
  x <- x[file.exists(x)]
  if (length(x = x) > 0) {
    lapply(
      X = x,
      FUN = source
    )
  }
  invisible(x = left_out)
}
