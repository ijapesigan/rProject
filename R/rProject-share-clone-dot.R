.ShareClone <- function(clone) {
  # stop unless clone is a clean clone of the share repository at its
  # upstream (share.sh fetches and resets it on the host)
  if (!dir.exists(paths = file.path(clone, ".git"))) {
    stop(
      paste0(
        "\n\nNo clone of the share repository in ",
        clone,
        ". Run bash .setup/scripts/share.sh on the host.\n\n"
      ),
      call. = FALSE
    )
  }
  dirty <- .VerifyGit(private = clone, args = c("status", "--porcelain"))
  ahead <- .VerifyGit(
    private = clone,
    args = c("log", "--oneline", "@{upstream}..HEAD")
  )
  if (length(x = dirty) > 0L || length(x = ahead) > 0L) {
    stop(
      paste0(
        "\n\n",
        clone,
        " has changes or commits that are not pushed.",
        " Push them, or run bash .setup/scripts/share.sh, which resets the",
        " clone to the share repository.\n\n"
      ),
      call. = FALSE
    )
  }
  invisible(x = normalizePath(path = clone))
}
