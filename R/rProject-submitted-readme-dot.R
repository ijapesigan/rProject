.SubmittedReadme <- function(path,
                             round,
                             date,
                             journal,
                             id,
                             files,
                             skipped,
                             share,
                             differs) {
  # the README of a round: what was submitted, and what it was built from
  # (the private commit, the share commits, the image, rProject), and the
  # SHA-256 of each file
  private <- file.path(path, ".verify")
  commit <- character(length = 0L)
  if (dir.exists(paths = file.path(private, ".git"))) {
    commit <- .VerifyGit(private = private, args = c("rev-parse", "HEAD"))
  }
  lock <- .LockRead(path = path)
  field <- function(x) {
    ifelse(
      test = is.null(x = x) || length(x = x) == 0L || !nzchar(x = x[1]),
      yes = "not recorded",
      no = paste0("`", x[1], "`")
    )
  }
  short <- function(x) {
    substr(x = x, start = 1L, stop = 7L)
  }
  shared <- share[!is.na(x = share$base), , drop = FALSE]
  share_line <- if (nrow(x = shared) == 0L) {
    "- Share repository: none of these documents is shared"
  } else {
    c(
      "- Share repository (the commit each document is in step with):",
      paste0(
        "  - ",
        shared$stem,
        ": `",
        short(x = shared$base),
        "`",
        ifelse(
          test = is.na(x = shared$behind),
          yes = " (not compared with the private commit)",
          no = ifelse(
            test = shared$behind,
            yes = " (behind: the private repository changed the source since)",
            no = ""
          )
        ),
        ifelse(
          test = !is.na(x = shared$unported) & shared$unported > 0L,
          yes = paste0(" (", shared$unported, " file(s) with unported edits)"),
          no = ""
        )
      )
    )
  }
  differs_line <- if (length(x = differs) == 1L && is.na(x = differs)) {
    "- Working tree: not compared (no clone of the private repository)"
  } else if (length(x = differs) == 0L) {
    "- Working tree: the sources of these documents are as in that commit"
  } else {
    paste0(
      "- Working tree: differs from that commit in ",
      paste0("`", differs, "`", collapse = ", "),
      " (send them)"
    )
  }
  title <- paste0(
    ifelse(test = nzchar(x = id), yes = paste0(id, ": files"), no = "Files"),
    " of the round ",
    round,
    " (",
    date,
    ")"
  )
  c(
    paste0("# ", title),
    "",
    paste0(
      "Journal: ",
      ifelse(test = nzchar(x = journal), yes = journal, no = "not recorded"),
      ". Manuscript: ",
      ifelse(test = nzchar(x = id), yes = id, no = "not recorded"),
      "."
    ),
    paste0(
      "Copied from `.setup/latex/clean/` (`make latexclean`) by",
      " `rProject::Submitted()` on ",
      date,
      "; the author uploads them."
    ),
    "",
    paste0("- Private commit: ", field(x = commit)),
    differs_line,
    share_line,
    paste0("- Image: ", field(x = lock$image), " (the lock of the last build)"),
    paste0(
      "- rProject: ",
      ifelse(
        test = is.null(x = lock$rproject_version),
        yes = "not recorded",
        no = paste0(
          lock$rproject_version,
          " (`",
          short(x = lock$rproject_sha),
          "`; the lock of the last build)"
        )
      )
    ),
    "",
    paste0(
      "Each `.pdf` is the clean document; `-tracked.pdf` shows the changes;",
      " each `.zip` holds the clean `.tex`, its figures, styles, and",
      " references."
    ),
    if (length(x = skipped) > 0L) {
      paste0(
        "No tracked PDF for ",
        paste(skipped, collapse = ", "),
        ": the document has no tracked changes (there is none, or it has",
        " the same content as the clean PDF)."
      )
    },
    "",
    "## SHA-256",
    "",
    "```text",
    paste0(
      vapply(X = files, FUN = .LockSha256, FUN.VALUE = character(length = 1L)),
      "  ",
      basename(path = files)
    ),
    "```"
  )
}
