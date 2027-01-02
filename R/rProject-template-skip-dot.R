#' Paths of a Shared Set That a Type Leaves Out
#'
#' A type takes whole sets (`.TemplateSets()`). An `infra` project has no
#' R, knitr, or LaTeX of rProject's kind (its `doc/` is plain `.tex`), so
#' it leaves out the LaTeX preamble, the knitr scripts, `load.R`, and
#' `texHelper` of the `common` set and keeps the shared layer only (the
#' scripts, the `Makefile`, and its own files). A `docker` project (an
#' image) leaves out the same folders, and the file `image-lock.sh`: an
#' image has no lock (`Lock()`), and no docker workflow calls the script.
#'
#' `.TemplateFiles()` matches each entry as a prefix of the path, so an
#' entry is a folder (with a trailing slash) or the full path of one file.
#'
#' @author Ivan Jacob Agaloos Pesigan
#'
#' @return A named list: for each type that leaves something out, the
#'   folders (with a trailing slash) and the files (full paths) of the
#'   template that it does not get.
#'
#' @examples
#' \dontrun{
#' .TemplateSkip()$docker
#' }
#'
#' @family Project Functions
#' @keywords rProject template internal
#' @noRd
.TemplateSkip <- function() {
  list(
    infra = c(
      ".setup/latex/",
      ".setup/load/",
      ".setup/r-miscellaneous/"
    ),
    website = c(
      ".setup/latex/",
      ".setup/load/",
      ".setup/r-miscellaneous/"
    ),
    docker = c(
      ".setup/latex/",
      ".setup/load/",
      ".setup/r-miscellaneous/",
      ".setup/scripts/image-lock.sh"
    )
  )
}
