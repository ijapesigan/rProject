#' List the Sponsors of the Grant Template
#'
#' The sponsors a grant project can name (`sponsor` in `project.R`): the
#' folders `once/grant-<sponsor>/` of the template root.
#'
#' @author Ivan Jacob Agaloos Pesigan
#'
#' @param root Character string.
#'   The template root (`inst/template/`).
#' @return Returns the sponsors (character vector).
#' @examples
#' \dontrun{
#' .GrantSponsors(root = file.path("inst", "template"))
#' }
#' @keywords internal
#' @noRd
.GrantSponsors <- function(root) {
  sub(
    pattern = "^grant-",
    replacement = "",
    x = list.files(
      path = file.path(root, "once"),
      pattern = "^grant-"
    )
  )
}
