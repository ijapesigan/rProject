.PublicUntrack <- function(path) {
  # git applies .gitignore to untracked files only, and make auto commits
  # the index of the public clone (clone.sh): a file that was public once
  # stays public after the project ignores it. Take every tracked file that
  # the project's own .gitignore files ignore out of the index (the working
  # file stays), and return the names; `left` are those still tracked.
  # Only the .gitignore files count, not a machine's global ignore file.
  removed <- character(length = 0L)
  left <- character(length = 0L)
  if (file.exists(file.path(path, ".git"))) {
    args <- c(
      "-c",
      "core.quotePath=false",
      "ls-files",
      "-ci",
      "--exclude-per-directory=.gitignore"
    )
    removed <- .VerifyGit(private = path, args = args)
    if (length(x = removed) > 0L) {
      suppressWarnings(
        expr = system2(
          command = "git",
          args = c(
            "-C",
            .ShellQuote(x = path),
            "rm",
            "--cached",
            "--quiet",
            "--pathspec-from-file=-"
          ),
          input = removed,
          stdout = FALSE,
          stderr = FALSE
        )
      )
      left <- .VerifyGit(private = path, args = args)
    }
  }
  list(removed = removed, left = left)
}
