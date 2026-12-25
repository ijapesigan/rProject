#' Knit `.setup/latex/*.Rtex`
#'
#' @author Ivan Jacob Agaloos Pesigan
#'
#' @inheritParams LibPaths
#' @param file Character string or `NULL`.
#'   One document (its name without the extension); `NULL` for all.
#' @return Called for its side effects; the value is not meaningful.
#' @examples
#' \dontrun{
#' LatexKnit(path = getwd())
#' LatexKnit(path = getwd(), file = "paper-cover-letter")
#' }
#' @export
LatexKnit <- function(path,
                      file = NULL) {
  only <- function(files) {
    if (is.null(x = file)) {
      files
    } else {
      files[
        tools::file_path_sans_ext(x = basename(path = files)) == file
      ]
    }
  }
  detritus <- Detritus(path = path)$tex_folder
  latex <- file.path(
    path,
    ".setup",
    "latex"
  )
  rtex_files <- list.files(
    path = latex,
    pattern = "\\.Rtex$",
    full.names = TRUE,
    all.files = TRUE
  )
  rtex_files <- only(files = rtex_files)
  if (length(x = rtex_files) > 0) {
    lapply(
      X = rtex_files,
      FUN = function(i) {
        tex_file <- sub(
          pattern = "\\.Rtex$",
          replacement = "\\.tex",
          x = basename(path = i)
        )
        knitr::knit(
          input = i,
          output = file.path(
            detritus,
            tex_file
          ),
          envir = new.env()
        )
      }
    )
  }
  tex_files <- list.files(
    path = latex,
    pattern = "\\.tex$",
    full.names = TRUE,
    all.files = TRUE
  )
  tex_files <- only(files = tex_files)
  if (length(x = tex_files) > 0) {
    # overwrite: a .tex that changed must replace the copy of the last run
    file.copy(
      from = tex_files,
      to = detritus,
      overwrite = TRUE
    )
  }
}
