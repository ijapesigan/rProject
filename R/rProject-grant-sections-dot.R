#' The Sponsor's Section of a Grant Project's `AGENTS.md`
#'
#' @author Ivan Jacob Agaloos Pesigan
#'
#' @param path Character string.
#'   The project folder.
#' @param type Character vector.
#'   The project's types (`.AIType()`).
#' @return Returns the text of `inst/ai/section-grant-<sponsor>.md` as one
#'   string, empty in another type or without a sponsor.
#' @examples
#' \dontrun{
#' .GrantSections(path = getwd(), type = "grant")
#' }
#' @keywords internal
#' @noRd
.GrantSections <- function(path,
                           type) {
  text <- character(length = 0L)
  if ("grant" %in% type) {
    sponsor <- .TemplateSettings(path = path)$sponsor
    if (length(x = sponsor) > 0L && nzchar(x = sponsor[1])) {
      section <- system.file(
        "ai",
        paste0("section-grant-", sponsor[1], ".md"),
        package = "rProject"
      )
      if (nzchar(x = section)) {
        text <- c("", readLines(con = section, warn = FALSE))
      }
    }
  }
  paste(text, collapse = "\n")
}
