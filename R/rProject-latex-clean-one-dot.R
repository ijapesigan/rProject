#' Write the Clean Copy of One LaTeX Document
#'
#' Builds `.setup/latex/clean/<stem>/` from the knitted
#' `detritus/tex/<stem>.tex`: the clean `.tex` (`.LatexCleanText()`), its
#' figures and local styles (`.LatexCleanAssets()`), a `bib.bib` with the
#' cited entries only (`.LatexCleanBib()`), the compiled PDF and its `.bbl`,
#' and, with `tracked = TRUE`, `<stem>-tracked.pdf`. With `zip = TRUE`,
#' also `.setup/latex/clean/<stem>.zip`. It stops if a compilation fails.
#'
#' @author Ivan Jacob Agaloos Pesigan
#'
#' @param path Path to the project root.
#' @param stem Character string.
#'   The document's name without extension.
#' @param files Character vector.
#'   The files under `.setup/`, relative to the project root.
#' @inheritParams LatexClean
#' @return Returns the path of the folder.
#'
#' @examples
#' \dontrun{
#' .LatexCleanOne(
#'   path = getwd(),
#'   stem = "paper",
#'   files = list.files(path = ".setup", recursive = TRUE),
#'   zip = TRUE,
#'   tracked = TRUE
#' )
#' }
#'
#' @keywords internal
#' @noRd
.LatexCleanOne <- function(path,
                           stem,
                           files,
                           zip,
                           tracked) {
  clean <- file.path(path, ".setup", "latex", "clean")
  folder <- file.path(clean, stem)
  unlink(x = folder, recursive = TRUE)
  dir.create(path = folder, showWarnings = FALSE, recursive = TRUE)
  source <- paste(
    readLines(
      con = file.path(path, "detritus", "tex", paste0(stem, ".tex")),
      warn = FALSE,
      encoding = "UTF-8"
    ),
    collapse = "\n"
  )
  source <- .LatexCleanInputs(text = source, path = path, files = files)
  views <- if (tracked) {
    c(clean = stem, tracked = paste0(stem, "-tracked"))
  } else {
    c(clean = stem)
  }
  bib <- character(length = 0L)
  for (view in names(x = views)) {
    assets <- .LatexCleanAssets(
      text = .LatexCleanText(text = source, view = view),
      path = path,
      files = files,
      folder = folder
    )
    if (length(x = assets$missing) > 0) {
      stop(
        paste0(
          "LatexClean: ",
          stem,
          ": figures not found: ",
          paste(assets$missing, collapse = ", ")
        ),
        call. = FALSE
      )
    }
    bib <- unique(x = c(bib, assets$bib))
    writeLines(
      text = enc2utf8(x = assets$text),
      con = file.path(folder, paste0(views[[view]], ".tex")),
      useBytes = TRUE
    )
  }
  bib_file <- file.path(folder, "bib.bib")
  bib_lines <- unlist(
    x = lapply(
      X = bib,
      FUN = function(i) {
        readLines(con = i, warn = FALSE, encoding = "UTF-8")
      }
    )
  )
  if (length(x = bib) > 0) {
    writeLines(text = bib_lines, con = bib_file, useBytes = TRUE)
  }
  tex <- file.path(folder, paste0(views, ".tex"))
  compile <- function() {
    for (i in tex) {
      problems <- .LatexCleanCompile(tex = i)
      if (length(x = problems) > 0) {
        # the tracked view strikes deleted text out: a citation or a
        # footnote there is a likely cause, and LaTeX points elsewhere
        hint <- character(length = 0L)
        if (endsWith(x = i, suffix = "-tracked.tex")) {
          rows <- .LintTexRevision(path = path)
          if (nrow(x = rows) > 0) {
            hint <- c(
              paste(
                "A citation or \\footnote in \\deleted or in the old side",
                "of \\replaced can cause this (take it out of that text):"
              ),
              paste0("  ", rows$file, ":", rows$line)
            )
          }
        }
        stop(
          paste0(
            "LatexClean: ",
            basename(path = i),
            " did not compile cleanly",
            " (see its log in ",
            folder,
            "):\n",
            paste(c(problems, hint), collapse = "\n")
          ),
          call. = FALSE
        )
      }
    }
  }
  if (length(x = bib) > 0) {
    # compile with every entry, then keep the cited ones (both views) and
    # compile again: the reader gets only the references the text cites
    for (i in tex) {
      .LatexCleanCompile(tex = i)
    }
    writeLines(
      text = .LatexCleanBib(
        lines = bib_lines,
        keys = .LatexCleanKeys(
          files = sub(pattern = "\\.tex$", replacement = "", x = tex)
        )
      ),
      con = bib_file,
      useBytes = TRUE
    )
  }
  compile()
  # keep the clean .tex, .bbl, and PDF, the tracked PDF, bib.bib, assets
  keep <- c(
    paste0(stem, c(".tex", ".bbl", ".pdf")),
    if (tracked) {
      paste0(stem, "-tracked.pdf")
    },
    "bib.bib"
  )
  outputs <- list.files(path = folder, all.files = TRUE, no.. = TRUE)
  by_products <- outputs[
    startsWith(x = outputs, prefix = stem) & !(outputs %in% keep) &
      !dir.exists(paths = file.path(folder, outputs))
  ]
  unlink(x = file.path(folder, by_products))
  if (zip) {
    archive <- file.path(clean, paste0(stem, ".zip"))
    unlink(x = archive)
    owd <- setwd(dir = clean)
    on.exit(expr = setwd(dir = owd), add = TRUE)
    utils::zip(zipfile = archive, files = stem, flags = "-r9Xq")
  }
  folder
}
