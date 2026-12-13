.DependenciesLibs <- function(path) {
  # the public export drops .setup/r-dependencies/<lib>/: write the library
  # names to .setup/r-dependencies/libs.txt and keep only that file in the
  # export, so the house checks still know the locked copies in R/
  deps <- file.path(path, ".setup", "r-dependencies")
  libs_file <- file.path(deps, "libs.txt")
  package <- read.dcf(
    file = file.path(path, "DESCRIPTION"),
    fields = "Package"
  )[[1]]
  libs <- sort(
    x = setdiff(
      x = list.dirs(path = deps, full.names = FALSE, recursive = FALSE),
      y = c("", package)
    )
  )
  if (length(x = libs) == 0) {
    unlink(x = libs_file)
  } else {
    if (
      !file.exists(libs_file) ||
        !identical(x = readLines(con = libs_file, warn = FALSE), y = libs)
    ) {
      writeLines(text = libs, con = libs_file, sep = "\n")
    }
    gitignore_file <- file.path(deps, ".gitignore")
    gitignore <- c("*", "*/", "!libs.txt")
    if (
      !file.exists(gitignore_file) ||
        !identical(
          x = readLines(con = gitignore_file, warn = FALSE),
          y = gitignore
        )
    ) {
      writeLines(text = gitignore, con = gitignore_file, sep = "\n")
    }
  }
  invisible(x = libs)
}
