#' Write an Infra Project's Own Files
#'
#' Writes the files of `once/infra/`, each once, when missing; after that
#' they are the project's. It also names the private repository, when
#' missing: `.RepoInfoWrite()` does that only in a project without
#' `.setup/repo/`, and the template creates that folder first.
#'
#' @author Ivan Jacob Agaloos Pesigan
#'
#' @param path Character string.
#'   The project folder.
#' @param type Character string.
#'   The template type.
#' @param root Character string.
#'   The template root (`inst/template/`).
#' @param check Logical.
#'   If `TRUE`, nothing is written.
#' @return Returns the paths of the files that were (or would be) written.
#' @examples
#' \dontrun{
#' .InfraOnce(
#'   path = getwd(),
#'   type = "infra",
#'   root = file.path("inst", "template"),
#'   check = TRUE
#' )
#' }
#' @keywords internal
#' @noRd
.InfraOnce <- function(path,
                       type,
                       root,
                       check) {
  written <- character(length = 0L)
  if (identical(x = type, y = "infra")) {
    written <- .TemplateOnceSets(
      path = path,
      sets = "infra",
      root = root,
      check = check
    )
    private <- file.path(".setup", "repo", "private-github.md")
    if (!file.exists(file.path(path, private))) {
      written <- c(written, private)
      if (!check) {
        writeLines(
          text = paste0("jeksterslab-psu/", .VerifyProject(path = path)),
          con = file.path(path, private)
        )
      }
    }
  }
  written
}
