.ConformResults <- function(path) {
  # generated files belong in results/ of a stage folder
  # (.setup/data-analysis/, .setup/data-process/); everything outside it
  # is a source. A file outside results/ that is not a script (.R, .Rmd,
  # .md, .sh) is a file to move. not-run/ is left alone.
  stages <- file.path(".setup", c("data-analysis", "data-process"))
  files <- unlist(
    x = lapply(
      X = stages[dir.exists(paths = file.path(path, stages))],
      FUN = function(stage) {
        found <- list.files(
          path = file.path(path, stage),
          all.files = TRUE,
          recursive = TRUE
        )
        file.path(stage, found, fsep = "/")
      }
    ),
    use.names = FALSE
  )
  files <- as.character(x = files)
  keep <- !grepl(pattern = "/(results|not-run)/", x = files) &
    !grepl(pattern = "\\.(r|rmd|md|sh)$", x = files, ignore.case = TRUE) &
    basename(path = files) != ".gitignore"
  .ConformRow(
    rule = "results-folder",
    class = "decide",
    file = files[keep],
    message = paste(
      "not a script and outside results/",
      "(move a generated file to results/ of its stage folder)"
    )
  )
}
