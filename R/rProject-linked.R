#' Compare the Copies of the Source Libraries
#'
#' The files in `.setup/r-dependencies/<lib>/` are copies of the files in
#' `R/` of the library `<lib>`, regular files that go up with each send.
#' They are changed only in the library.
#' `Linked()` compares each one, by content, with the pushed state of its
#' library: `R/` of the `.verify` clone of the library project next to this
#' one (`<lib>`, `devel-<lib>`, or `cran-<lib>`).
#'
#' The status of a file is `same`, `differs`, `name differs`
#' (the source has only the `-dot` variant of the name), `no source`
#' (the library does not have the file), or `not checked`
#' (no `.verify` clone of the library).
#'
#' @author Ivan Jacob Agaloos Pesigan
#'
#' @inheritParams LibPaths
#' @param functions Character string or `NULL`.
#'   A folder that holds the libraries as `<lib>/<file>`, to compare with
#'   instead of the `.verify` clones.
#' @return Returns a data frame with the columns `file` and `status`,
#'   invisibly.
#' @examples
#' \dontrun{
#' Linked(path = getwd())
#' }
#' @export
Linked <- function(path,
                   functions = NULL) {
  sources <- list()
  if (is.null(x = functions)) {
    sources <- .LinkedSources(path = path)
  } else if (!dir.exists(paths = functions)) {
    stop(
      paste0("\n\nNo folder ", functions, ".\n\n"),
      call. = FALSE
    )
  }
  status <- .LinkedStatus(
    path = path,
    functions = functions,
    sources = sources
  )
  bad <- status$status != "same"
  message(
    paste0(
      "\n\n",
      paste0(
        status$file[bad],
        ": ",
        status$status[bad],
        "\n"
      )[seq_len(length.out = sum(bad))],
      collapse = ""
    ),
    nrow(x = status),
    " copies: ",
    sum(!bad),
    " same as the pushed libraries, ",
    sum(bad),
    " not.\n\n"
  )
  invisible(x = status)
}
