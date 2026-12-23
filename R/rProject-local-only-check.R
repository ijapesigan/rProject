.CheckLocalOnly <- function(path) {
  # a review (type "review"), or a project whose private repository is
  # "none", stays on this machine: nothing is sent, shared, or published
  type <- .TemplateSettings(path = path)$type
  private <- .RepoInfo(path = path)$private_github
  if (
    identical(x = type, y = "review") ||
      identical(x = private, y = "none")
  ) {
    stop(
      paste0(
        "\n\n",
        path,
        " is local only (a review, or .setup/repo/private-github.md is",
        " none). Nothing was sent, shared, or published.\n\n"
      ),
      call. = FALSE
    )
  }
  invisible(x = NULL)
}
