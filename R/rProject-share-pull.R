#' Read the Co-Authors' Edits to a Shared Manuscript (`make sharepull`)
#'
#' Compares the share repository (fetched by `.setup/scripts/share.sh`)
#' with the commit the working copy of the manuscript is in step with
#' (`.setup/repo/share-state.tsv`) and writes, in
#' `.setup/latex/clean/<stem>-incoming/` (private):
#' `commits.txt` (who changed what, and when), `incoming.diff` (the changes
#' to `<stem>/`), `new/` (the co-authors' version), and
#' `new/<stem>-latexdiff.tex` with its PDF when it compiles (the changes
#' marked by latexdiff). The PDFs in `<stem>/pdf/` and the Word copy in
#' `<stem>/word/` ([Share()]) are left out: they are for reading, and a
#' returned Word copy goes through [WordPull()].
#'
#' The edits are then ported into the source (`.Rtex`) by hand, as tracked
#' changes (`\added`, `\deleted`, `\replaced`) and comments (`\comment`).
#' Text that R writes (numbers, tables, figures) is changed in the R code,
#' not in the knitted text. When the port is done, `done = TRUE` records the
#' share repository's head as the new base, so [Share()] runs again.
#'
#' Overleaf's review comments and tracked changes do not reach the share
#' repository: co-authors write comments as `% NAME: ...` lines.
#'
#' @author Ivan Jacob Agaloos Pesigan
#'
#' @inheritParams Share
#' @param done Logical.
#'   If `TRUE`, record that the edits up to the share repository's head are
#'   ported.
#' @return Returns the path of the incoming folder, or with `done = TRUE`
#'   the new base, invisibly.
#' @examples
#' \dontrun{
#' SharePull(path = getwd(), file = "manuscript")
#' SharePull(path = getwd(), file = "manuscript", done = TRUE)
#' }
#' @export
SharePull <- function(path,
                      file,
                      clone = .ShareDir(path = path),
                      done = FALSE) {
  .CheckLocalOnly(path = path)
  path <- normalizePath(path = path)
  stem <- .ShareStem(file = file)
  clone <- .ShareClone(clone = clone)
  base <- .ShareState(path = path, stem = stem)
  if (is.na(x = base)) {
    stop(
      paste0("\n\n", stem, " was never shared: run make share.\n\n"),
      call. = FALSE
    )
  }
  head <- .VerifyGit(private = clone, args = c("rev-parse", "@{upstream}"))
  if (done) {
    .ShareState(path = path, stem = stem, base = head)
    message(
      paste0(
        "\n\nPorted up to ",
        substr(x = head, start = 1L, stop = 7L),
        ": .setup/repo/share-state.tsv changed",
        " (it goes with the next make send).\n\n"
      )
    )
    return_value <- head
  } else {
    incoming <- file.path(
      path,
      ".setup",
      "latex",
      "clean",
      paste0(stem, "-incoming")
    )
    unlink(x = incoming, recursive = TRUE)
    dir.create(path = incoming, showWarnings = FALSE, recursive = TRUE)
    # the PDFs and the Word copy (Share()) are not edits to port
    exclude <- .ShareExclude(stem = stem)
    commits <- .VerifyGit(
      private = clone,
      args = c(
        "log", "--date=short", .ShellQuote(x = "--format=%h %ad %an: %s"),
        paste0(base, "..@{upstream}"), "--", stem, exclude
      )
    )
    writeLines(text = commits, con = file.path(incoming, "commits.txt"))
    writeLines(
      text = .VerifyGit(
        private = clone,
        args = c("diff", base, "@{upstream}", "--", stem, exclude)
      ),
      con = file.path(incoming, "incoming.diff"),
      useBytes = TRUE
    )
    new <- file.path(incoming, "new")
    dir.create(path = new, showWarnings = FALSE)
    from <- file.path(clone, stem)
    files <- list.files(path = from, recursive = TRUE, all.files = TRUE)
    files <- files[!grepl(pattern = "^(pdf|word)/", x = files)]
    for (i in files) {
      dir.create(
        path = dirname(path = file.path(new, i)),
        showWarnings = FALSE,
        recursive = TRUE
      )
      file.copy(from = file.path(from, i), to = file.path(new, i))
    }
    pdf <- character(length = 0)
    tex <- file.path(new, paste0(stem, ".tex"))
    latexdiff <- nzchar(x = Sys.which(names = "latexdiff"))
    if (length(x = commits) > 0L && file.exists(tex) && latexdiff) {
      old <- file.path(incoming, paste0(stem, "-old.tex"))
      writeLines(
        text = .VerifyGit(
          private = clone,
          args = c("show", paste0(base, ":", stem, "/", stem, ".tex"))
        ),
        con = old,
        useBytes = TRUE
      )
      marked <- file.path(new, paste0(stem, "-latexdiff.tex"))
      suppressWarnings(
        expr = system2(
          command = "latexdiff",
          args = c(.ShellQuote(x = old), .ShellQuote(x = tex)),
          stdout = marked,
          stderr = FALSE
        )
      )
      if (file.exists(marked) && file.size(marked) > 0) {
        .LatexCleanCompile(tex = marked)
        pdf <- sub(pattern = "\\.tex$", replacement = ".pdf", x = marked)
        pdf <- pdf[file.exists(pdf)]
      }
    }
    message(
      paste0(
        "\n\n",
        length(x = commits),
        " commit(s) in the share repository after ",
        substr(x = base, start = 1L, stop = 7L),
        ifelse(
          test = length(x = commits) > 0L,
          yes = paste0(":\n", paste(commits, collapse = "\n")),
          no = "."
        ),
        "\nIncoming: ",
        incoming,
        ifelse(
          test = length(x = pdf) > 0L,
          yes = paste0("\nMarked PDF: ", pdf),
          no = ""
        ),
        "\nPort the edits into the source, then make sharepull FILE=",
        stem,
        " DONE=TRUE.\n\n"
      )
    )
    return_value <- incoming
  }
  invisible(x = return_value)
}
