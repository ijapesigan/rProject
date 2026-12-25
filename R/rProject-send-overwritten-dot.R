.SendOverwritten <- function(path,
                             private,
                             files,
                             base = NULL) {
  # the listed files that a commit which is not a send (no
  # "Log: .setup/logs/" line: the user's push from Overleaf) changed since
  # `base`, and that the send replaces with a different version; one line
  # each. `base`: the commit before the session's first pull, which
  # verify.sh keeps in <work>/tmp/verify/<project>.base. A push older than
  # `base` is found when the copy here is an older version of the file
  # (.SendOverwrittenBase()); with no `base`, only those are found
  if (is.null(x = base)) {
    base_file <- file.path(
      dirname(path = path),
      "tmp",
      "verify",
      paste0(.VerifyProject(path = path), ".base")
    )
    base <- ""
    if (file.exists(base_file)) {
      base <- c(readLines(con = base_file, n = 1L, warn = FALSE), "")[1]
    }
  }
  known <- grepl(pattern = "^[0-9a-f]{7,40}$", x = base) && length(
    x = .VerifyGit(
      private = private,
      args = c(
        "rev-parse",
        "-q",
        "--verify",
        .ShellQuote(x = paste0(base, "^{commit}"))
      )
    )
  ) > 0L
  lines <- lapply(
    X = files,
    FUN = function(file) {
      commits <- character(length = 0L)
      if (known) {
        commits <- .VerifyGit(
          private = private,
          args = c(
            "log",
            .ShellQuote(x = "--format=%h %s"),
            "--invert-grep",
            .ShellQuote(x = "--grep=^Log: \\.setup/logs/"),
            .ShellQuote(x = paste0(base, "..HEAD")),
            "--",
            .ShellQuote(x = file)
          )
        )
      }
      theirs <- .VerifyGit(
        private = private,
        args = c(
          "rev-parse",
          "-q",
          "--verify",
          .ShellQuote(x = paste0("HEAD:", file))
        )
      )
      mine <- .VerifyGit(
        private = private,
        args = c(
          "hash-object",
          "--no-filters",
          "--",
          .ShellQuote(x = file.path(path, file))
        )
      )
      line <- character(length = 0L)
      if (!identical(x = mine, y = theirs)) {
        # a stale copy (an older version of the file): the user's commits
        # after that version, whenever they were pushed
        commits <- union(
          x = commits,
          y = .SendOverwrittenBase(
            private = private,
            file = file,
            mine = mine
          )
        )
        if (length(x = commits) > 0L) {
          line <- paste0(
            "overwrites: ",
            file,
            " (",
            paste(commits, collapse = "; "),
            ")"
          )
        }
      }
      line
    }
  )
  as.character(x = unlist(x = lines))
}
