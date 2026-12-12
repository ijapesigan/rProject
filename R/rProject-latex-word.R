#' Write a Word Copy of a Manuscript (`make word`)
#'
#' Converts the clean copy of one LaTeX document (see [LatexClean()]) to
#' Word, for co-authors who do not use LaTeX. The LaTeX PDF is the real
#' version: the Word file is a copy to read, edit, and comment on, and it is
#' never converted back. [WordPull()] lists the edits and comments of a
#' returned copy, to be ported into the source.
#'
#' The text, citations (APA), reference list, equations, tables, figures
#' (as PNG, TikZ pictures too), and the numbers of cross-references are
#' kept; the blue of added text is only in the PDF. The notes for the
#' co-authors (lines `% NOTE (name): ...`, which [LatexClean()] keeps) become
#' Word comments by that name on the next paragraph; [WordPull()] leaves
#' them out of its list. The layout is simple:
#' double spaced, with the tables and figures where the source has them.
#' An apa7 document in journal mode (`jou`) is
#' converted in manuscript mode (`man`), also in the PDF next to the Word
#' file; the source keeps its mode. `LatexWord()` stops when a table, a
#' figure, or a citation is missing from the Word file, and lists smaller
#' losses in `report.txt`.
#'
#' The output is in `.setup/latex/clean/<stem>-word/` (private): the
#' `<stem>.docx`, the PDF to send with it, `report.txt`, and `versions/`
#' with every copy made, which [WordPull()] compares with. It needs pandoc,
#' latexmk, and, for PDF figures, pdftoppm.
#'
#' @author Ivan Jacob Agaloos Pesigan
#'
#' @param path Path to the project root.
#' @param file Character string.
#'   One document (`<stem>`, `<stem>.Rtex`, or `<stem>.tex`).
#' @param latexclean Logical.
#'   If `TRUE`, run [LatexClean()] first.
#'   If `FALSE`, convert the existing clean copy.
#' @return Returns the path of the Word file invisibly.
#' @examples
#' \dontrun{
#' LatexWord(path = getwd(), file = "manuscript")
#' }
#' @export
LatexWord <- function(path,
                      file,
                      latexclean = TRUE) {
  path <- normalizePath(path = path)
  stem <- .ShareStem(file = file)
  if (latexclean) {
    LatexClean(path = path, file = stem, zip = FALSE, tracked = FALSE)
  }
  clean <- file.path(path, ".setup", "latex", "clean")
  from <- file.path(clean, stem)
  if (!file.exists(file.path(from, paste0(stem, ".tex")))) {
    stop(
      paste0("\n\nNo clean copy: ", from, ". Run make latexclean.\n\n"),
      call. = FALSE
    )
  }
  work <- tempfile(pattern = "word")
  dir.create(path = work)
  on.exit(expr = unlink(x = work, recursive = TRUE), add = TRUE)
  file.copy(
    from = list.files(path = from, full.names = TRUE),
    to = work,
    recursive = TRUE
  )
  tex <- file.path(work, paste0(stem, ".tex"))
  text <- .LatexWordMode(
    text = paste(
      readLines(con = tex, warn = FALSE, encoding = "UTF-8"),
      collapse = "\n"
    )
  )
  writeLines(text = enc2utf8(x = text), con = tex, useBytes = TRUE)
  # for the PDF and the numbers of the cross-references
  .LatexCleanCompile(tex = tex)
  pdf <- file.path(work, paste0(stem, ".pdf"))
  if (!file.exists(pdf)) {
    stop(
      paste0("\n\nThe clean copy did not compile: ", from, ".\n\n"),
      call. = FALSE
    )
  }
  # the PDF has the added text in blue, the Word copy in black
  text <- .LatexCleanBlack(text = text)
  text <- .LatexWordTikz(text = text, folder = work)
  lost <- attr(x = text, which = "lost")
  text <- .LatexWordText(
    text = text,
    labels = .LatexWordLabels(
      aux = file.path(work, paste0(stem, ".aux"))
    )
  )
  missing <- attr(x = text, which = "missing")
  text <- .LatexWordFigures(text = text, folder = work)
  # the notes for the co-authors (% NOTE lines) as Word comments
  text <- .LatexWordComments(text = text)
  attr(x = text, which = "missing") <- missing
  writeLines(
    text = enc2utf8(x = text),
    con = file.path(work, "word.tex"),
    useBytes = TRUE
  )
  bib <- file.path(work, "bib.bib")
  cites <- file.exists(bib) &&
    any(grepl(pattern = "^[ \t]*@", x = readLines(con = bib, warn = FALSE)))
  csl <- .LatexWordCsl()[1]
  support <- system.file("word", package = "rProject")
  messages <- .WordPandoc(
    args = c(
      "word.tex", "--from=latex", "--to=docx", "--output=word.docx",
      paste0("--lua-filter=", file.path(support, "word.lua")),
      paste0("--reference-doc=", file.path(support, "reference.docx")),
      if (cites) {
        c(
          "--citeproc",
          "--bibliography=bib.bib",
          if (!is.na(x = csl)) {
            paste0("--csl=", csl)
          }
        )
      }
    ),
    folder = work
  )
  if (cites && is.na(x = csl)) {
    messages <- c(
      messages,
      "apa.csl not found in TeX Live: the citations are in the Chicago style"
    )
  }
  if (lost > 0L) {
    messages <- c(
      messages,
      paste("TikZ figures not in the Word copy (see the PDF):", lost)
    )
  }
  docx <- file.path(work, "word.docx")
  check <- .LatexWordCheck(text = text, docx = docx, messages = messages)
  out <- file.path(clean, paste0(stem, "-word"))
  versions <- file.path(out, "versions")
  dir.create(path = versions, showWarnings = FALSE, recursive = TRUE)
  report <- c(
    paste0(
      names(x = check$counts),
      ": ",
      check$counts
    ),
    paste("PROBLEM:", check$problems)[seq_along(along.with = check$problems)],
    paste("check:", check$notes)[seq_along(along.with = check$notes)]
  )
  writeLines(text = report, con = file.path(out, "report.txt"))
  if (length(x = check$problems) > 0L) {
    stop(
      paste0(
        "\n\nThe Word copy of ",
        stem,
        " is not complete:\n",
        paste(check$problems, collapse = "\n"),
        "\n\n"
      ),
      call. = FALSE
    )
  }
  target <- file.path(out, paste0(stem, ".docx"))
  file.copy(from = docx, to = target, overwrite = TRUE)
  file.copy(
    from = pdf,
    to = file.path(out, basename(path = pdf)),
    overwrite = TRUE
  )
  file.copy(
    from = docx,
    to = file.path(
      versions,
      paste0(
        stem,
        "-",
        format(x = Sys.time(), format = "%Y-%m-%d-%H%M%S"),
        ".docx"
      )
    ),
    overwrite = TRUE
  )
  message(
    paste0(
      "\n\nWord copy: ",
      target,
      "\n",
      paste(report, collapse = "\n"),
      "\nSend it with the PDF next to it. When it comes back: make wordpull",
      " FILE=",
      stem,
      " DOCX=<file>.\n\n"
    )
  )
  invisible(x = target)
}
