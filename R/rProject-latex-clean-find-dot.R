#' Find a File That a LaTeX Document Uses
#'
#' Looks for `name` as the project's `latexmkrc` lets LaTeX find it:
#' as an absolute path (starting with `/`, a drive letter as in `C:/`
#' or `C:\`, or a Windows network path `\\server`),
#' relative to the project root, then anywhere under
#' `.setup/` (`TEXINPUTS=./.setup//`), by its relative path.
#' Without an extension, each of `ext` is tried in turn.
#'
#' @author Ivan Jacob Agaloos Pesigan
#'
#' @param name Character string.
#'   The file name as the document gives it.
#' @param path Path to the project root.
#' @param files Character vector.
#'   The files under `.setup/`, relative to the project root.
#' @param ext Character vector.
#'   Extensions to try when `name` has none (with the dot).
#' @return Returns the absolute path, or `NA` when the file is not found
#'   (for example a file of the TeX distribution).
#'
#' @examples
#' \dontrun{
#' .LatexCleanFind(
#'   name = "figures/pdf/plot",
#'   path = getwd(),
#'   files = list.files(path = ".setup", recursive = TRUE),
#'   ext = c(".pdf", ".png")
#' )
#' }
#'
#' @keywords internal
#' @noRd
.LatexCleanFind <- function(name,
                            path,
                            files,
                            ext = "") {
  name <- trimws(x = name)
  candidates <- if (nzchar(x = tools::file_ext(x = name))) {
    name
  } else {
    c(paste0(name, ext), name)
  }
  found <- NA_character_
  for (candidate in candidates) {
    absolute <- grepl(
      pattern = "^(/|[A-Za-z]:[/\\\\]|\\\\\\\\)",
      x = candidate
    )
    if (absolute && file.exists(candidate)) {
      found <- candidate
      break
    }
    relative <- sub(pattern = "^\\./", replacement = "", x = candidate)
    here <- file.path(path, relative)
    if (file.exists(here) && !dir.exists(paths = here)) {
      found <- normalizePath(path = here)
      break
    }
    hits <- files[
      files == relative | endsWith(x = files, suffix = paste0("/", relative))
    ]
    if (length(x = hits) > 0) {
      found <- normalizePath(
        path = file.path(path, hits[order(nchar(x = hits))][1])
      )
      break
    }
  }
  found
}
