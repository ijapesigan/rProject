#' Write a Grant Project's Own Files
#'
#' Writes the files of `once/grant/` and of the sponsor
#' (`once/grant-<sponsor>/`), each once, when missing; after that they are
#' the project's. It also names the private repository, when missing:
#' `.RepoInfoWrite()` does that only in a project without `.setup/repo/`,
#' and the template creates that folder first.
#'
#' @author Ivan Jacob Agaloos Pesigan
#'
#' @param path Character string.
#'   The project folder.
#' @param type Character string.
#'   The template type.
#' @param sponsor Character string or `NULL`.
#'   The sponsor in `project.R`.
#' @param root Character string.
#'   The template root (`inst/template/`).
#' @param check Logical.
#'   If `TRUE`, nothing is written.
#' @return Returns the paths of the files that were (or would be) written.
#' @examples
#' \dontrun{
#' .GrantOnce(
#'   path = getwd(),
#'   type = "grant",
#'   sponsor = "nih",
#'   root = file.path("inst", "template"),
#'   check = TRUE
#' )
#' }
#' @keywords internal
#' @noRd
.GrantOnce <- function(path,
                       type,
                       sponsor,
                       root,
                       check) {
  written <- character(length = 0L)
  if (identical(x = type, y = "grant")) {
    sets <- "grant"
    if (length(x = sponsor) > 0L && nzchar(x = sponsor[1])) {
      sponsors <- .GrantSponsors(root = root)
      if (!(sponsor[1] %in% sponsors)) {
        stop(
          paste0(
            "\n\nUnknown sponsor \"",
            sponsor[1],
            "\" in .setup/scripts/project.R.\nUse one of: ",
            paste(sponsors, collapse = ", "),
            ".\n\n"
          ),
          call. = FALSE
        )
      }
      sets <- c(sets, paste0("grant-", sponsor[1]))
    }
    written <- .TemplateOnceSets(
      path = path,
      sets = sets,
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
