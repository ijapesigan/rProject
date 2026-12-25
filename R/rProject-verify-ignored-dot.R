.VerifyIgnored <- function(path,
                           files) {
  # the files that the project's own root .gitignore ignores: the file
  # alone, in an empty repository (the rules of git; a nested .gitignore
  # and the user's global one do not count). None without the file, without
  # files, or without git
  source <- file.path(path, ".gitignore")
  out <- character(length = 0L)
  if (length(x = files) > 0L && file.exists(source)) {
    root <- tempfile(pattern = "ignored")
    dir.create(path = root)
    on.exit(expr = unlink(x = root, recursive = TRUE), add = TRUE)
    file.copy(from = source, to = root)
    out <- tryCatch(
      expr = {
        system2(
          command = "git",
          args = c("init", "-q", .ShellQuote(x = root)),
          stdout = FALSE,
          stderr = FALSE
        )
        suppressWarnings(
          expr = system2(
            command = "git",
            args = c(
              "-C",
              .ShellQuote(x = root),
              "-c",
              "core.excludesFile=",
              "-c",
              "core.quotePath=false",
              "check-ignore",
              "--no-index",
              "--stdin"
            ),
            input = files,
            stdout = TRUE,
            stderr = FALSE
          )
        )
      },
      error = function(e) {
        character(length = 0L)
      },
      warning = function(w) {
        character(length = 0L)
      }
    )
  }
  files[files %in% out]
}
