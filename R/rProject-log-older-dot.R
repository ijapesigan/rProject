.LogOlder <- function(path,
                      private,
                      log,
                      files) {
  # for a fix-up: the files that were last modified before the last push of
  # this log (the newest commit that holds a change of it), so their
  # difference is not the fix-up's. None when the log was never pushed
  out <- character(length = 0L)
  pushed <- .VerifyGit(
    private = private,
    args = c(
      "log",
      "-1",
      "--format=%ct",
      "--",
      .ShellQuote(x = file.path(".setup", "logs", log))
    )
  )
  if (length(x = pushed) == 1L) {
    modified <- as.numeric(x = file.mtime(file.path(path, files)))
    out <- files[!is.na(x = modified) & modified < as.numeric(x = pushed)]
  }
  out
}
