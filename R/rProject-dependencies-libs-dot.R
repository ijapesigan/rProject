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
    # a public copy has no <lib> folders, only libs.txt: keep it while R/
    # holds a locked copy of a library it names (the house checks read it)
    named <- character(length = 0L)
    if (file.exists(libs_file)) {
      named <- trimws(x = readLines(con = libs_file, warn = FALSE))
      named <- named[nzchar(x = named)]
    }
    copies <- list.files(path = file.path(path, "R"))
    keep <- any(
      vapply(
        X = named,
        FUN = function(lib) {
          any(startsWith(x = copies, prefix = paste0(lib, "-")))
        },
        FUN.VALUE = logical(length = 1L)
      )
    )
    if (!keep) {
      unlink(x = libs_file)
    }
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
