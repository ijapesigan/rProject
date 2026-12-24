#' Clean Copies of the LaTeX Documents (`make latexclean`)
#'
#' Writes, for each LaTeX document with tracked changes, a folder that
#' compiles on its own, for co-authors or a journal:
#' `.setup/latex/clean/<stem>/` holds the `.tex` with the changes accepted
#' (the text of `\added` and the new text of `\replaced` in blue, as
#' `\new{...}`) and without comments or `\todo` notes, its figures
#' (`figures/`) and
#' local style files, a `bib.bib` with the cited entries only, the `.bbl`,
#' and the PDF; with `tracked = TRUE`, also `<stem>-tracked.pdf` (the
#' changes marked). With `zip = TRUE`, also `.setup/latex/clean/<stem>.zip`.
#'
#' The source is the knitted `.tex` in `detritus/tex/` (values filled in,
#' so no R is needed to compile it); `LatexKnit()` runs first when a knitted
#' file is missing or older than its source. Each copy is compiled without
#' the project's `latexmkrc`, and `LatexClean()` stops if a compilation
#' has errors, undefined citations or references, or missing files.
#'
#' The documents are those in `.setup/latex/` (`.Rtex` or `.tex`) that load
#' `changes` or `rproject-revision` (not a response letter, which loads it
#' with the option `letter`), or the one named by `file`. The markup
#' handled: `\added`, `\deleted`, `\replaced`, `\highlight`, `\comment`,
#' `\definechangesauthor`, `\listofchanges` (`changes`), `\todo`
#' (`todonotes`), and the revision anchors `\revlabel`; the block from
#' `% begin revision support` to `% end revision support` is dropped.
#'
#' `.setup/latex/clean/` is private: its `.gitignore` keeps it out of the
#' public repository (the `.gitignore` too), and `Verify()` and
#' `SizeCheck()` skip it.
#'
#' @author Ivan Jacob Agaloos Pesigan
#'
#' @param path Path to the project root.
#' @param file Character string or `NULL`.
#'   One document (`<stem>`, `<stem>.Rtex`, or `<stem>.tex`); `NULL` for
#'   every document with tracked changes.
#' @param zip Logical.
#'   Also write `.setup/latex/clean/<stem>.zip`.
#' @param tracked Logical.
#'   Also compile the tracked-changes view (`<stem>-tracked.pdf`).
#' @return Returns the paths of the folders (invisibly).
#'
#' @examples
#' \dontrun{
#' LatexClean(path = getwd())
#' LatexClean(path = getwd(), file = "paper-manuscript")
#' }
#' @export
LatexClean <- function(path,
                       file = NULL,
                       zip = TRUE,
                       tracked = TRUE) {
  path <- normalizePath(path = path)
  latex <- file.path(path, ".setup", "latex")
  sources <- list.files(path = latex, pattern = "\\.(Rtex|tex)$")
  stems <- unique(
    x = sub(pattern = "\\.(Rtex|tex)$", replacement = "", x = sources)
  )
  if (!is.null(x = file)) {
    wanted <- sub(
      pattern = "\\.(Rtex|tex)$",
      replacement = "",
      x = basename(path = file)
    )
    if (!(wanted %in% stems)) {
      stop(
        paste0("LatexClean: no ", wanted, ".Rtex or .tex in .setup/latex/."),
        call. = FALSE
      )
    }
    stems <- wanted
  }
  knitted <- file.path(path, "detritus", "tex", paste0(stems, ".tex"))
  newest <- vapply(
    X = stems,
    FUN = function(stem) {
      own <- sources[startsWith(x = sources, prefix = paste0(stem, "."))]
      max(as.numeric(x = file.mtime(file.path(latex, own))))
    },
    FUN.VALUE = numeric(length = 1L)
  )
  stale <- !file.exists(knitted) |
    as.numeric(x = file.mtime(knitted)) < newest
  if (any(stale, na.rm = TRUE)) {
    LatexKnit(path = path)
  }
  revision <- vapply(
    X = knitted,
    FUN = function(i) {
      lines <- character(length = 0L)
      if (file.exists(i)) {
        lines <- readLines(con = i, warn = FALSE)
      }
      # a response letter cites the pages and has no tracked changes
      any(
        grepl(
          pattern = paste0(
            "^[^%]*\\\\usepackage(\\[[^]]*\\])?",
            "\\{[^}]*(changes|rproject-revision)[^}]*\\}"
          ),
          x = lines
        ) &
          !grepl(pattern = "\\[letter\\]", x = lines)
      )
    },
    FUN.VALUE = logical(length = 1L)
  )
  if (is.null(x = file)) {
    stems <- stems[revision]
  }
  if (length(x = stems) == 0) {
    message("LatexClean: no document in .setup/latex/ loads changes.")
    invisible(x = character(length = 0L))
  } else {
    clean <- file.path(latex, "clean")
    dir.create(path = clean, showWarnings = FALSE, recursive = TRUE)
    writeLines(
      # no "!.gitignore": the folder is private, so the file ignores itself
      text = c("*", "*/"),
      con = file.path(clean, ".gitignore")
    )
    files <- list.files(
      path = file.path(path, ".setup"),
      recursive = TRUE,
      all.files = TRUE
    )
    files <- file.path(".setup", files)
    files <- files[!startsWith(x = files, prefix = ".setup/latex/clean/")]
    folders <- vapply(
      X = stems,
      FUN = function(stem) {
        folder <- .LatexCleanOne(
          path = path,
          stem = stem,
          files = files,
          zip = zip,
          tracked = tracked
        )
        message(paste0("LatexClean: ", folder))
        folder
      },
      FUN.VALUE = character(length = 1L),
      USE.NAMES = FALSE
    )
    invisible(x = folders)
  }
}
