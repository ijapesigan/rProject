.ShareRenamed <- function(path,
                          clone,
                          stem) {
  # the shared documents (share-state.tsv) that have no source in
  # .setup/latex/ any more (renamed or archived): remove each folder from
  # the share clone (staged), unless the share repository changed it after
  # the last share; returns the stems to drop from share-state.tsv
  file <- file.path(path, ".setup", "repo", "share-state.tsv")
  gone <- character(length = 0)
  if (file.exists(file)) {
    state <- utils::read.delim(
      file = file,
      colClasses = "character"
    )
    source <- file.path(path, ".setup", "latex", state$stem)
    old <- state$stem != stem &
      !file.exists(paste0(source, ".Rtex")) &
      !file.exists(paste0(source, ".tex"))
    for (i in which(x = old)) {
      name <- state$stem[i]
      if (!dir.exists(paths = file.path(clone, name))) {
        gone <- c(gone, name)
        next
      }
      changed <- .VerifyGit(
        private = clone,
        args = c(
          "diff",
          "--name-only",
          state$base[i],
          "@{upstream}",
          "--",
          .ShellQuote(x = name)
        )
      )
      # a status: git could not compare (for example, an unknown commit)
      compared <- is.null(x = attr(x = changed, which = "status"))
      if (compared && length(x = changed) == 0L) {
        unlink(x = file.path(clone, name), recursive = TRUE)
        .VerifyGit(
          private = clone,
          args = c("add", "--all", "--force", "--", .ShellQuote(x = name))
        )
        gone <- c(gone, name)
        message(
          paste0(
            "\n\nRemoved from the share repository: ",
            name,
            "/ (no source in .setup/latex/).\n"
          )
        )
      } else {
        message(
          paste0(
            "\n\nKept in the share repository: ",
            name,
            "/ has no source in .setup/latex/, but it changed after the last",
            " share. Port the edits, then delete the folder.\n"
          )
        )
      }
    }
  }
  gone
}
