#' No Overleaf Mirror
#'
#' Whether `.setup/repo/private-overleaf.md` says `none`: the project has no
#' Overleaf mirror, on purpose. `Verify()` ("Repo info") and `Conform()`
#' (rule `repo`) read it here, so that they agree.
#'
#' @author Ivan Jacob Agaloos Pesigan
#'
#' @param info List. The output of `.RepoInfo()`, which reads the first
#'   non-empty line of each file, trimmed (a final newline does not matter).
#'
#' @return `TRUE` when the file says `none`, `FALSE` otherwise.
#'
#' @examples
#' \dontrun{
#' .RepoOverleafNone(info = .RepoInfo(path = "."))
#' }
#'
#' @noRd
.RepoOverleafNone <- function(info) {
  identical(x = info$private_overleaf, y = "none")
}
