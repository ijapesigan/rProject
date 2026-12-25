#' Check the Public Export
#'
#' Checks the working tree that `make auto` is about to publish
#' (after `clone.sh` swaps in the public `.git`):
#' `origin` is the repository in `.setup/repo/public-github.md`,
#' no private files (e.g., `.setup/ai/`, `.setup/logs/`, `AGENTS.md`),
#' no file larger than 50 MB,
#' no tokens ([SecretScan()]) in the files that would be published,
#' no workflow of the public repository that the push would delete,
#' and no public script in `.setup/data-analysis/` or
#' `.setup/data-process/` that names a script the `.gitignore` holds back
#' (the public CI sources every public script).
#' `make auto` calls `Public()` before `git add`,
#' so a failed check stops the push.
#'
#' Git applies `.gitignore` to untracked files only, so a file that was
#' public once would stay public after the project ignores it.
#' `Public()` takes every tracked file that the project's `.gitignore`
#' files ignore out of the index of the public clone (the working file
#' stays, and so do the older public commits), and names each one;
#' `git add --all` then commits the removal.
#'
#' @author Ivan Jacob Agaloos Pesigan
#'
#' @inheritParams LibPaths
#' @return Returns the files that would be published, invisibly.
#' @examples
#' \dontrun{
#' Public(path = getwd())
#' }
#' @export
Public <- function(path) {
  .CheckLocalOnly(path = path)
  .PublicRemote(path = path)
  untracked <- .PublicUntrack(path = path)
  exported <- .PublicExport(root = path)
  problems <- c(
    paste(
      untracked$left,
      "(ignored, but still tracked)"
    )[seq_along(along.with = untracked$left)],
    .VerifyPublic(private = path),
    .PublicWorkflows(path = path),
    .PublicScripts(path = path, exported = exported)
  )
  # tokens in files that stay private (e.g., gitignored) are not published
  secrets <- suppressMessages(
    expr = suppressWarnings(
      expr = SecretScan(
        path = path,
        error = FALSE
      )
    )
  )
  secrets <- secrets[secrets$file %in% exported, , drop = FALSE]
  problems <- c(
    problems,
    paste0(secrets$file, ":", secrets$line, " (", secrets$type, ")")[
      seq_len(length.out = nrow(x = secrets))
    ]
  )
  if (length(x = problems) > 0L) {
    stop(
      paste0(
        "\n\nThe public export of ",
        path,
        " is not safe. Nothing was published:\n",
        paste0("- ", problems, collapse = "\n"),
        "\n\nFix .gitignore or remove the files, then rerun make auto.\n\n"
      ),
      call. = FALSE
    )
  }
  if (length(x = untracked$removed) > 0L) {
    message(
      paste0(
        "\n\nRemoved from the public repository (tracked, but ignored by",
        " .gitignore; the files stay here, and the older public commits",
        " still hold them):\n",
        paste0("- ", untracked$removed, collapse = "\n")
      )
    )
  }
  message(
    paste0(
      "\n\nPublic export of ",
      path,
      ": ",
      length(x = exported),
      " files; no private files, no files over 50 MB, no tokens.\n\n"
    )
  )
  invisible(x = exported)
}
