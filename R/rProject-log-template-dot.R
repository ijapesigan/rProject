.LogTemplate <- function(path,
                         log,
                         topic,
                         summary,
                         section) {
  date <- substr(x = log, start = 1, stop = 10)
  specs <- list.files(
    path = file.path(path, ".setup", "ai", "specs"),
    pattern = paste0("^[0-9]{4}-[0-9]{2}-[0-9]{2}-", topic, "\\.md$")
  )
  spec <- ifelse(
    test = length(x = specs) > 0L,
    yes = paste0(
      "Spec: .setup/ai/specs/",
      sort(x = specs, decreasing = TRUE)[1]
    ),
    no = "Spec: TODO"
  )
  c(
    paste0("# ", date, ": ", topic),
    "",
    spec,
    "",
    "## Commit message",
    "",
    "```text",
    summary,
    "",
    "- TODO",
    "",
    paste0("Log: .setup/logs/", log),
    "```",
    "",
    "## Pushes",
    "",
    "| Commit | Date | Result |",
    "|---|---|---|",
    "| (pending) | | |",
    "",
    section,
    "## Make commands run",
    "",
    .LogImage(),
    "- TODO",
    "",
    "## Needs compute node",
    "",
    "- (none)"
  )
}
