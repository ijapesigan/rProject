.LogProtected <- function(files) {
  # results and data: a file missing here is not a deletion by itself (the
  # private repository is the reference; a pushed result saves a long run).
  # Generated files live in results/ of a stage folder; until a project
  # moves them there, a non-script file of a stage folder counts too.
  stage <- "^\\.setup/data-(analysis|process)/"
  data <- paste0(
    "^(data|\\.setup/data-raw|\\.setup/data-private|",
    "\\.setup/data-dependencies|\\.setup/latex/figures|",
    "\\.sim/output|\\.sim/logs)/"
  )
  grepl(pattern = data, x = files) |
    grepl(pattern = paste0(stage, "(.*/)?results/"), x = files) |
    (
      grepl(pattern = stage, x = files) &
        !grepl(pattern = "\\.(r|rmd|md|sh)$", x = files, ignore.case = TRUE)
    )
}
