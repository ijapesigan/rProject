.SubmittedShare <- function(path,
                            stems,
                            clone) {
  # the share repository of each document, for the README of a round:
  # `base`, the share commit the working copy is in step with
  # (.setup/repo/share-state.tsv; NA when the document was never shared);
  # `at`, the private commit that share was written from (the subject of a
  # commit of Share(); NA after a port, or without the clone); `behind`,
  # TRUE when the private repository changed the document's source after
  # `at`; and `unported`, the number of files the co-authors changed after
  # `base` (NA without the clone)
  has_clone <- dir.exists(paths = file.path(clone, ".git"))
  private <- file.path(path, ".verify")
  has_private <- dir.exists(paths = file.path(private, ".git"))
  rows <- lapply(
    X = stems,
    FUN = function(stem) {
      base <- .ShareState(path = path, stem = stem)
      at <- NA_character_
      behind <- NA
      unported <- NA_integer_
      if (!is.na(x = base) && has_clone) {
        unported <- length(
          x = .ShareChanged(path = path, clone = clone, stem = stem)
        )
        subject <- .VerifyGit(
          private = clone,
          args = c("log", "-1", "--format=%s", base)
        )
        found <- grepl(pattern = " at [0-9a-f]{7,40}$", x = subject)
        if (length(x = subject) == 1L && found) {
          at <- sub(pattern = "^.* at ", replacement = "", x = subject)
        }
      }
      if (!is.na(x = at) && has_private) {
        later <- .VerifyGit(
          private = private,
          args = c(
            "diff", "--name-only", at, "HEAD", "--",
            .ShellQuote(
              x = file.path(
                ".setup",
                "latex",
                paste0(stem, c(".Rtex", ".tex"))
              )
            )
          )
        )
        behind <- length(x = later) > 0L
      }
      data.frame(
        stem = stem,
        base = base,
        at = at,
        behind = behind,
        unported = unported
      )
    }
  )
  do.call(what = rbind, args = rows)
}
