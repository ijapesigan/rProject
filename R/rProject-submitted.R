#' Archive the Files of a Submitted Round (`make submitted`)
#'
#' Copies the files a journal receives into
#' `.setup/submitted/YYYY-MM-DD-<round>/` (private; sent to the private
#' repository with the next change set, never published): for each
#' document, the clean PDF (`<stem>.pdf`), the tracked PDF
#' (`<stem>-tracked.pdf`) when it shows changes, and the zip of the clean
#' sources (`<stem>.zip`), all from `.setup/latex/clean/`
#' ([LatexClean()]), which is generated and stays on the machine.
#' A `README.md` there records what the files were built from: the private
#' commit and whether the sources differ from it, the share commit of each
#' document, the image and the rProject version of the lock, and the
#' SHA-256 of each file.
#'
#' The documents are every LaTeX document of the project that has a clean
#' copy, or the ones named in `file`. A tracked PDF with the same content
#' as the clean PDF (a supplement or a letter without tracked changes) is
#' left out, and the README says so.
#'
#' `Submitted()` refuses, before it copies anything, when a clean PDF is
#' older than its source or a zip is missing or older than the clean copy
#' (run `make latexclean`), when the co-authors' edits in the share
#' repository are not ported ([SharePull()]), when the round's folder
#' exists (a submitted round is final; a correction is a new round), and
#' when a file is over 50 MB. It warns when the sources differ from the
#' private commit, and when the share repository is behind it.
#' Nothing is committed: `.setup/scripts/send.sh` sends the folder.
#'
#' @author Ivan Jacob Agaloos Pesigan
#'
#' @inheritParams Share
#' @param round Character string.
#'   The name of the round (`"r1"`, `"initial"`): letters, digits, `.`,
#'   `-`, and `_`.
#' @param file Character vector or `NULL`.
#'   The documents (`<stem>`, `<stem>.Rtex`, or `<stem>.tex`);
#'   `NULL` for every document with a clean copy.
#' @param journal,id Character strings.
#'   The journal and the manuscript number, for the README.
#' @param date Character string.
#'   The date of the round (`YYYY-MM-DD`); today by default.
#' @return Returns the path of the round's folder invisibly.
#' @examples
#' \dontrun{
#' Submitted(path = getwd(), round = "r1", journal = "Emotion", id = "EMO-1")
#' }
#' @export
Submitted <- function(path,
                      round,
                      file = NULL,
                      journal = "",
                      id = "",
                      clone = .ShareDir(path = path),
                      date = .LogDate()) {
  path <- normalizePath(path = path)
  .CheckSubmittedRound(round = round)
  stems <- .SubmittedStems(path = path, file = file)
  stale <- .SubmittedStale(path = path, stems = stems)
  if (length(x = stale) > 0L) {
    stop(
      paste0(
        "\n\nSubmitted: the clean copy is not current: ",
        paste(stale, collapse = ", "),
        ". Run make latexclean.\n\n"
      ),
      call. = FALSE
    )
  }
  share <- .SubmittedShare(path = path, stems = stems, clone = clone)
  unported <- share$stem[!is.na(x = share$unported) & share$unported > 0L]
  if (length(x = unported) > 0L) {
    stop(
      paste0(
        "\n\nSubmitted: the share repository has edits that are not ported",
        " in ",
        paste(unported, collapse = ", "),
        ". Run make sharepull, port them, then make sharepull DONE=TRUE.",
        "\n\n"
      ),
      call. = FALSE
    )
  }
  target <- file.path(path, ".setup", "submitted", paste0(date, "-", round))
  if (file.exists(target)) {
    stop(
      paste0(
        "\n\nSubmitted: ",
        target,
        " exists. A submitted round is final: a correction is a new",
        " round (another ROUND).\n\n"
      ),
      call. = FALSE
    )
  }
  clean <- file.path(path, ".setup", "latex", "clean")
  pdf <- file.path(clean, stems, paste0(stems, ".pdf"))
  tracked <- file.path(clean, stems, paste0(stems, "-tracked.pdf"))
  shows <- vapply(
    X = seq_along(along.with = stems),
    FUN = function(i) {
      file.exists(tracked[i]) &&
        !.SubmittedSame(clean = pdf[i], tracked = tracked[i])
    },
    FUN.VALUE = logical(length = 1L)
  )
  from <- c(pdf, tracked[shows], file.path(clean, paste0(stems, ".zip")))
  large <- from[file.size(from) > 50 * 1024^2]
  if (length(x = large) > 0L) {
    stop(
      paste0(
        "\n\nSubmitted: over 50 MB: ",
        paste(basename(path = large), collapse = ", "),
        ".\n\n"
      ),
      call. = FALSE
    )
  }
  differs <- .SubmittedDiffers(path = path, stems = stems)
  dir.create(path = target, recursive = TRUE)
  file.copy(from = from, to = target, copy.date = TRUE)
  files <- sort(x = file.path(target, basename(path = from)))
  writeLines(
    text = .SubmittedReadme(
      path = path,
      round = round,
      date = date,
      journal = journal,
      id = id,
      files = files,
      skipped = stems[!shows],
      share = share,
      differs = differs
    ),
    con = file.path(target, "README.md")
  )
  if (length(x = differs) > 0L && !all(is.na(x = differs))) {
    warning(
      paste0(
        "Submitted: the sources differ from the private commit: ",
        paste(differs, collapse = ", "),
        ". Send them, so that the commit in the README has this text."
      ),
      call. = FALSE
    )
  }
  behind <- share$stem[!is.na(x = share$behind) & share$behind]
  if (length(x = behind) > 0L) {
    warning(
      paste0(
        "Submitted: the share repository is behind the private commit for ",
        paste(behind, collapse = ", "),
        ". Share the documents (share.sh) if the co-authors should have",
        " this version."
      ),
      call. = FALSE
    )
  }
  message(
    paste0(
      "\nSubmitted: ",
      file.path(".setup", "submitted", basename(path = target)),
      ": ",
      length(x = files),
      " files and README.md, ",
      sprintf(fmt = "%.1f", sum(file.size(files)) / 1024^2),
      " MB. It goes with the next send.\n"
    )
  )
  invisible(x = target)
}
