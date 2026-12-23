.PublicWorkflows <- function(path) {
  # make auto commits with git add --all: a workflow that the public HEAD has
  # and the folder lacks would be deleted from the public repository.
  problems <- character(length = 0)
  if (file.exists(file.path(path, ".git"))) {
    tracked <- .VerifyGit(
      private = path,
      args = c(
        "ls-tree", "-r", "--name-only", "HEAD", "--", ".github/workflows"
      )
    )
    tracked <- tracked[nzchar(x = tracked)]
    lost <- tracked[!file.exists(file.path(path, tracked))]
    if (length(x = lost) > 0L) {
      problems <- paste0(lost, " (the push would delete this workflow)")
    }
  }
  problems
}
