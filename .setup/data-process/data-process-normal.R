#' Data Process - `data/normal.rda`
#'
#' Reads `.setup/data-raw/normal.csv`.
DataProcessNormal <- function() {
  rproj <- rprojroot::is_rstudio_project
  data_dir <- rproj$find_file(
    "data"
  )
  dir.create(
    path = data_dir,
    showWarnings = FALSE,
    recursive = TRUE
  )
  normal <- utils::read.csv(
    file = rproj$find_file(
      ".setup",
      "data-raw",
      "normal.csv"
    ),
    strip.white = TRUE
  )
  save(
    normal,
    file = file.path(
      data_dir,
      "normal.rda"
    ),
    version = 3
  )
}
DataProcessNormal()
rm(DataProcessNormal)
