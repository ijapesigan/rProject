#' Share the Clean Copy of a Manuscript (`make share`)
#'
#' Writes the clean copy of one manuscript with [LatexClean()] and puts it
#' in the clone of the share repository, in the folder `<stem>/`, for the
#' Overleaf project that the co-authors edit. The share repository is named
#' in `.setup/repo/share-github.md`; its clone is `<work>/share/<project>/`,
#' outside the project. The clean `.tex`, its figures and styles, and
#' `bib.bib` are shared for editing; the `.bbl` and the zip are not
#' (Overleaf compiles the copy).
#'
#' The PDFs are shared for reading, in `<stem>/pdf/`, at every share and
#' with or without the Word copy: the clean PDF (`<stem>.pdf`), the
#' reference copy of the document for every co-author, and the tracked PDF
#' (`<stem>-tracked.pdf`) when the document has tracked changes (a response
#' letter has none).
#'
#' With `word = TRUE` (the default), `Share()` also writes the Word copy
#' ([LatexWord()]) and puts the `.docx` in `<stem>/word/`, for
#' co-authors who edit in Word; it is made at every share, from the same
#' clean copy. It stops before it commits when the Word copy is not
#' complete. The folders `pdf/` and `word/` are not edits to port:
#' [SharePull()] and the check below ignore them. The first share with this
#' layout removes the `word/<stem>.pdf` of rProject 0.0.152 and older.
#'
#' `Share()` refuses when the share repository changed `<stem>/` after the
#' last share or port (`.setup/repo/share-state.tsv`): run [SharePull()]
#' first, port the edits into the source, and mark them with
#' `SharePull(done = TRUE)`. After a document is renamed or archived (no
#' source in `.setup/latex/`), the next `Share()` of any document removes
#' its old folder, unless the co-authors changed it.
#'
#' It commits but does not push:
#' `.setup/scripts/share.sh`, on the host, fetches the clone first and
#' pushes after. Then click "Pull GitHub changes into Overleaf" in the
#' share project.
#'
#' @author Ivan Jacob Agaloos Pesigan
#'
#' @param path Path to the project root.
#' @param file Character string.
#'   One document (`<stem>`, `<stem>.Rtex`, or `<stem>.tex`).
#' @param clone Character string.
#'   Path to the clone of the share repository.
#' @param latexclean Logical.
#'   If `TRUE`, run [LatexClean()] first, with the tracked view.
#'   If `FALSE`, share the existing clean copy.
#' @param word Logical.
#'   If `TRUE`, share the Word copy (the `.docx`) in `<stem>/word/`.
#'   If `NULL` (the default), `TRUE` unless the environment variable
#'   `RPROJECT_SHARE_WORD` is `FALSE` (`share.sh <image> <stem> noword`).
#' @return Returns the SHA of the share commit invisibly
#'   (`NA` when nothing changed).
#' @examples
#' \dontrun{
#' Share(path = getwd(), file = "manuscript")
#' }
#' @export
Share <- function(path,
                  file,
                  clone = .ShareDir(path = path),
                  latexclean = TRUE,
                  word = NULL) {
  .CheckLocalOnly(path = path)
  path <- normalizePath(path = path)
  if (is.null(x = word)) {
    word <- Sys.getenv(x = "RPROJECT_SHARE_WORD") != "FALSE"
  }
  stem <- .ShareStem(file = file)
  clone <- .ShareClone(clone = clone)
  base <- .ShareState(path = path, stem = stem)
  if (!is.na(x = base)) {
    changed <- .VerifyGit(
      private = clone,
      args = c(
        "diff", "--name-only", base, "@{upstream}", "--", stem,
        .ShareExclude(stem = stem)
      )
    )
    if (length(x = changed) > 0L) {
      stop(
        paste0(
          "\n\nThe share repository changed ",
          stem,
          "/ after ",
          base,
          ": ",
          paste(changed, collapse = ", "),
          ".\nRun make sharepull FILE=",
          stem,
          ", port the edits, then make sharepull FILE=",
          stem,
          " DONE=TRUE.\n\n"
        ),
        call. = FALSE
      )
    }
  }
  if (latexclean) {
    LatexClean(path = path, file = stem, zip = FALSE, tracked = TRUE)
  }
  clean <- file.path(path, ".setup", "latex", "clean", stem)
  if (!file.exists(file.path(clean, paste0(stem, ".tex")))) {
    stop(
      paste0("\n\nNo clean copy: ", clean, ". Run make latexclean.\n\n"),
      call. = FALSE
    )
  }
  # the PDFs, for reading: the clean one always, the tracked one if any
  pdfs <- file.path(clean, paste0(stem, c(".pdf", "-tracked.pdf")))
  if (!file.exists(pdfs[1])) {
    stop(
      paste0("\n\nNo clean PDF: ", pdfs[1], ". Run make latexclean.\n\n"),
      call. = FALSE
    )
  }
  if (word) {
    LatexWord(path = path, file = stem, latexclean = FALSE)
  }
  files <- list.files(path = clean, recursive = TRUE, all.files = TRUE)
  skip <- grepl(pattern = "\\.(bbl|zip)$", x = files) |
    files %in% paste0(stem, ".pdf") |
    startsWith(x = files, prefix = paste0(stem, "-tracked."))
  files <- files[!skip]
  target <- file.path(clone, stem)
  unlink(x = target, recursive = TRUE)
  for (i in files) {
    dir.create(
      path = dirname(path = file.path(target, i)),
      showWarnings = FALSE,
      recursive = TRUE
    )
    file.copy(from = file.path(clean, i), to = file.path(target, i))
  }
  dir.create(
    path = file.path(target, "pdf"),
    showWarnings = FALSE,
    recursive = TRUE
  )
  file.copy(from = pdfs[file.exists(pdfs)], to = file.path(target, "pdf"))
  if (word) {
    from <- file.path(
      path,
      ".setup",
      "latex",
      "clean",
      paste0(stem, "-word")
    )
    dir.create(path = file.path(target, "word"), showWarnings = FALSE)
    file.copy(
      from = file.path(from, paste0(stem, ".docx")),
      to = file.path(target, "word")
    )
  }
  gone <- .ShareRenamed(path = path, clone = clone, stem = stem)
  # forced: a global .gitignore may list PDFs, and the figures are PDFs
  .VerifyGit(
    private = clone,
    args = c("add", "--all", "--force", "--", stem)
  )
  staged <- .VerifyGit(
    private = clone,
    args = c("diff", "--cached", "--name-only")
  )
  sha <- NA_character_
  if (length(x = staged) == 0L) {
    message("\n\nNothing to share: the share repository has this copy.\n")
  } else {
    private <- file.path(path, ".verify")
    at <- if (dir.exists(paths = file.path(private, ".git"))) {
      .VerifyGit(
        private = private,
        args = c("rev-parse", "--short", "HEAD")
      )
    } else {
      character(length = 0)
    }
    subject <- paste0(
      "Share ",
      stem,
      ": the clean copy of ",
      .VerifyProject(path = path),
      if (length(x = at) == 1L) {
        paste0(" at ", at)
      }
    )
    .VerifyGit(
      private = clone,
      args = c(
        "commit", "-q", "-m", .ShellQuote(x = subject),
        "-m", .ShellQuote(
          x = paste(
            "Written by rProject::Share(). Edit it in Overleaf;",
            "the edits are ported to the source by SharePull()."
          )
        )
      )
    )
    sha <- .VerifyGit(private = clone, args = c("rev-parse", "HEAD"))
    if (length(x = .VerifyGit(
      private = clone,
      args = c("diff", "--cached", "--name-only")
    )) > 0L) {
      stop(
        paste0("\n\ngit commit failed in ", clone, ".\n\n"),
        call. = FALSE
      )
    }
    .ShareState(path = path, stem = stem, base = sha)
    for (i in gone) {
      .ShareState(path = path, stem = i, base = NA_character_)
    }
    message(
      paste0(
        "\n\nCommitted ",
        substr(x = sha, start = 1L, stop = 7L),
        " in ",
        clone,
        ": ",
        subject,
        "\n",
        length(x = staged),
        " file(s) changed. Push it (share.sh does), then click",
        " \"Pull GitHub changes into Overleaf\" in the share project.",
        "\n.setup/repo/share-state.tsv changed: it goes with the next",
        " make send.\n\n"
      )
    )
  }
  invisible(x = sha)
}
