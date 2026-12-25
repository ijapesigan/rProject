#' Commits Newer Than the Working Copy's Version
#'
#' The commits of a file in the private clone that are not sends (no
#' "Log: .setup/logs/" line: the user's pushes from Overleaf) and are newer
#' than the version the working copy holds. The working copy's blob is
#' looked up in the file's last 200 commits: when it is an older version,
#' the working copy is stale, and a send of it overwrites every commit
#' after that version, whenever the session started. A copy that is in no
#' version (changed here) gives nothing: its base is not known.
#'
#' @author Ivan Jacob Agaloos Pesigan
#'
#' @param private Character string. The clone of the private repository.
#' @param file Character string. The file, relative to the project.
#' @param mine Character string. The blob of the working copy
#'   (`git hash-object --no-filters`).
#'
#' @return A character vector of `"<sha> <subject>"`, newest first; empty
#'   when the copy is the pushed version or is in no version.
#'
#' @examples
#' \dontrun{
#' .SendOverwrittenBase(
#'   private = ".verify",
#'   file = "R/foo.R",
#'   mine = "8baef1b4abc478178b004d62031cf7fe6db6f903"
#' )
#' }
#'
#' @noRd
.SendOverwrittenBase <- function(private,
                                 file,
                                 mine) {
  history <- function(format,
                      extra) {
    .VerifyGit(
      private = private,
      args = c(
        "log",
        "-n",
        "200",
        .ShellQuote(x = paste0("--format=", format)),
        extra,
        "--",
        .ShellQuote(x = file)
      )
    )
  }
  out <- character(length = 0L)
  if (length(x = mine) == 1L && nzchar(x = mine)) {
    # the full hash of a commit, then its raw lines
    # (":<mode> <mode> <old> <new> ..."); --no-abbrev also makes %h long
    lines <- history(
      format = "%H",
      extra = c("-m", "--no-renames", "--no-abbrev", "--raw")
    )
    lines <- lines[nzchar(x = lines)]
    raw <- startsWith(x = lines, prefix = ":")
    commit <- cumsum(x = !raw)[raw]
    fields <- strsplit(x = lines[raw], split = "[ \t]")
    old <- vapply(
      X = fields,
      FUN = function(x) {
        x[3]
      },
      FUN.VALUE = character(length = 1L)
    )
    new <- vapply(
      X = fields,
      FUN = function(x) {
        x[4]
      },
      FUN.VALUE = character(length = 1L)
    )
    commits <- lines[!raw]
    # the newest commit that wrote the copy's version, or else the newest
    # one that replaced it: the commits after the version are newer
    newer <- integer(length = 0L)
    if (any(new == mine)) {
      newer <- seq_len(length.out = min(commit[new == mine]) - 1L)
    } else if (any(old == mine)) {
      newer <- seq_len(length.out = min(commit[old == mine]))
    }
    if (length(x = newer) > 0L) {
      # the commits that are not sends, as .SendOverwritten() names them
      user <- history(
        format = "%H %h %s",
        extra = c(
          "--invert-grep",
          .ShellQuote(x = "--grep=^Log: \\.setup/logs/")
        )
      )
      user <- user[
        sub(pattern = " .*$", replacement = "", x = user) %in% commits[newer]
      ]
      out <- sub(pattern = "^[0-9a-f]+ ", replacement = "", x = user)
    }
  }
  out
}
