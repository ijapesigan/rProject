#' Commit a Change Set to the Private Repository (`make send`)
#'
#' Copies the files that the change-set log lists as new or edited into the
#' clone of the private repository (`.verify`), at their paths in the
#' project, removes the files the log lists as deleted, and commits with the
#' log's commit message. Generated files and the template files that make
#' writes are left out.
#'
#' `Send()` does not push: SSH keys may not be visible in the container.
#' `.setup/scripts/send.sh`, on the host, pulls `.verify` first, runs
#' `make send`, pushes, and runs `make verify RECORD=TRUE`.
#' Before it copies anything, `Send()` runs [SecretScan()] on the listed files
#' and stops if one holds a token or is a secret file by its name.
#' `Send()` refuses when `.verify` has changes that are not committed, or
#' commits that are not pushed.
#' A send may overwrite: for each listed file that the user changed in the
#' private repository since `base` (a commit that is not a send, for example
#' a push from Overleaf) and that the send replaces with a different version,
#' `Send()` prints one line, `overwrites: <file> (<commit> <subject>)`.
#' History is the way back.
#'
#' @author Ivan Jacob Agaloos Pesigan
#'
#' @inheritParams Log
#' @param fixup Logical.
#'   If `TRUE`, use the lists and the commit message of the newest fix-up
#'   section of the log ([FixUp()]).
#'   Otherwise, use those of the change set itself.
#' @param private Character string.
#'   Path to the clone of the private repository.
#' @param base Character string.
#'   The commit since which the user's pushes are looked for.
#'   If `NULL`, the commit before the session's first pull, which
#'   `.setup/scripts/verify.sh` keeps in `<work>/tmp/verify/<project>.base`.
#' @return Returns the SHA of the new commit invisibly
#'   (`NA` when nothing changed).
#' @examples
#' \dontrun{
#' Send(path = getwd(), topic = "my-topic")
#' }
#' @export
Send <- function(path,
                 topic,
                 fixup = FALSE,
                 private = file.path(path, ".verify"),
                 base = NULL) {
  .CheckLocalOnly(path = path)
  path <- normalizePath(path = path)
  if (!dir.exists(paths = file.path(private, ".git"))) {
    stop(
      paste0(
        "\n\nNo clone of the private repository in ",
        private,
        ". Run bash .setup/scripts/verify.sh on the host.\n\n"
      ),
      call. = FALSE
    )
  }
  private <- normalizePath(path = private)
  dirty <- .VerifyGit(private = private, args = c("status", "--porcelain"))
  ahead <- .VerifyGit(
    private = private,
    args = c("log", "--oneline", "@{upstream}..HEAD")
  )
  if (length(x = dirty) > 0L || length(x = ahead) > 0L) {
    stop(
      paste0(
        "\n\n",
        private,
        " has changes or commits that are not pushed.",
        " Push or discard them first (bash .setup/scripts/verify.sh",
        " resets it to the private repository).\n\n"
      ),
      call. = FALSE
    )
  }
  listed <- .SendListed(
    path = path,
    topic = topic,
    fixup = fixup,
    private = private
  )
  message <- .SendMessage(
    lines = listed$lines,
    fixup = fixup
  )
  files <- listed$files
  present <- file.exists(file.path(path, files))
  if (any(!present)) {
    stop(
      paste0(
        "\n\nListed but not found: ",
        paste(files[!present], collapse = ", "),
        "\n\n"
      ),
      call. = FALSE
    )
  }
  .SendScan(path = path, files = files)
  overwritten <- .SendOverwritten(
    path = path,
    private = private,
    files = files,
    base = base
  )
  if (length(x = overwritten) > 0L) {
    message(paste0("\n", paste(overwritten, collapse = "\n"), "\n"))
  }
  for (file in files) {
    target <- file.path(private, file)
    dir.create(
      path = dirname(path = target),
      showWarnings = FALSE,
      recursive = TRUE
    )
    file.copy(
      from = file.path(path, file),
      to = target,
      overwrite = TRUE,
      copy.date = TRUE
    )
  }
  delete <- listed$delete[file.exists(file.path(private, listed$delete))]
  unlink(x = file.path(private, delete))
  if (length(x = delete) > 0L) {
    message(paste0("\n", paste0("deletes: ", delete, collapse = "\n"), "\n"))
  }
  # by name and forced: the .gitignore (which shapes the public export) lists
  # the private folders, so a plain add skips a new log or spec
  .VerifyGit(private = private, args = c("add", "--update"))
  if (length(x = files) > 0L) {
    .VerifyGit(
      private = private,
      args = c("add", "--force", "--", .ShellQuote(x = files))
    )
  }
  untracked <- files[
    !vapply(
      X = files,
      FUN = function(file) {
        length(
          x = .VerifyGit(
            private = private,
            args = c("ls-files", "--", .ShellQuote(x = file))
          )
        ) > 0L
      },
      FUN.VALUE = logical(length = 1L)
    )
  ]
  if (length(x = untracked) > 0L) {
    stop(
      paste0(
        "\n\ngit did not add: ",
        paste(untracked, collapse = ", "),
        "\n\n"
      ),
      call. = FALSE
    )
  }
  staged <- .VerifyGit(
    private = private,
    args = c("diff", "--cached", "--name-only")
  )
  sha <- NA_character_
  if (length(x = staged) == 0L) {
    message("\n\nNothing to commit: the private repository has these files.\n")
  } else {
    message_file <- tempfile(fileext = ".txt")
    on.exit(expr = unlink(x = message_file), add = TRUE)
    writeLines(text = message, con = message_file, useBytes = TRUE)
    before <- .VerifyGit(private = private, args = c("rev-parse", "HEAD"))
    .VerifyGit(
      private = private,
      args = c("commit", "-q", "-F", .ShellQuote(x = message_file))
    )
    if (identical(
      x = .VerifyGit(private = private, args = c("rev-parse", "HEAD")),
      y = before
    )) {
      stop(
        paste0("\n\ngit commit failed in ", private, ".\n\n"),
        call. = FALSE
      )
    }
    sha <- .VerifyGit(
      private = private,
      args = c("rev-parse", "--short", "HEAD")
    )
    message(
      paste0(
        "\n\nCommitted ",
        sha,
        " in ",
        private,
        ": ",
        listed$subject,
        "\n",
        length(x = staged),
        " file(s) changed",
        ifelse(
          test = length(x = delete) > 0L,
          yes = paste0(" (", length(x = delete), " deleted)"),
          no = ""
        ),
        ". Push it (send.sh does), then make verify RECORD=TRUE.\n\n"
      )
    )
  }
  invisible(x = sha)
}
