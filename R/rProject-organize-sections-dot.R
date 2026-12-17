.OrganizeSections <- function(path,
                              type) {
  # the AGENTS.md sections an organize project adds after the type's:
  # the scope's (inst/ai/section-organize-<scope>.md), then the project's
  # own rules (.setup/organize/local.md), which win over both
  text <- character(length = 0L)
  if ("organize" %in% type) {
    scope <- .TemplateSettings(path = path)$scope
    if (length(x = scope) > 0L && nzchar(x = scope[1])) {
      section <- system.file(
        "ai",
        paste0("section-organize-", scope[1], ".md"),
        package = "rProject"
      )
      if (nzchar(x = section)) {
        text <- c(text, "", readLines(con = section, warn = FALSE))
      }
    }
    local <- file.path(path, ".setup", "organize", "local.md")
    if (file.exists(local)) {
      lines <- readLines(con = local, warn = FALSE)
      # the file's own title becomes a section of AGENTS.md
      lines <- sub(pattern = "^# ", replacement = "## ", x = lines)
      text <- c(text, "", lines)
    }
  }
  paste(text, collapse = "\n")
}
