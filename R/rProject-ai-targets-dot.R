#' The "Make targets" Table of a Project
#'
#' Filters the rows of the "Make targets" table of `AGENTS.md`
#' (`inst/ai/agents.md`): a row stays when its target is a target of the
#' project's `Makefile`. The target of a row is the first word after
#' `make ` in its first cell (`make test [PARTS=4]` is `test`).
#' The `Makefile` is the project's own; when there is none, the one of the
#' project's template type; when neither exists, every row stays.
#' The row of `make all` keeps its text when `all` runs every target the
#' text names; otherwise the text is the prerequisites of `all`.
#'
#' @author Ivan Jacob Agaloos Pesigan
#'
#' @inheritParams LibPaths
#' @param text Character vector.
#'   The lines of `AGENTS.md`.
#' @param type Character vector.
#'   The project types of [AI()].
#' @param root Character string.
#'   The folder of the templates.
#' @return Returns `text` without the rows of the targets the `Makefile`
#'   does not have (character vector).
#' @examples
#' \dontrun{
#' .AITargets(
#'   text = readLines(con = "AGENTS.md"),
#'   path = getwd(),
#'   type = "container"
#' )
#' }
#' @keywords internal
#' @noRd
.AITargets <- function(text,
                       path,
                       type,
                       root = system.file(
                         "template",
                         package = "rProject",
                         mustWork = TRUE
                       )) {
  files <- c(
    file.path(path, "Makefile"),
    file.path(
      root,
      rev(
        x = .TemplateSets()[[.TemplateTypeGuess(path = path, type = type)]]
      ),
      "Makefile"
    )
  )
  files <- files[file.exists(files)]
  rules <- list()
  if (length(x = files) > 0L) {
    rules <- .AITargetsRules(file = files[1])
  }
  start <- which(x = text == "## Make targets")
  if (length(x = rules) > 0L && length(x = start) > 0L) {
    start <- start[1]
    index <- seq_along(along.with = text)
    end <- which(x = grepl(pattern = "^## ", x = text) & index > start)
    end <- c(end - 1L, length(x = text))[1]
    pattern <- "^\\| `make ([A-Za-z0-9_.-]+)[ `].*$"
    rows <- which(
      x = grepl(pattern = pattern, x = text) & index > start & index <= end
    )
    targets <- sub(pattern = pattern, replacement = "\\1", x = text[rows])
    # make all: what the Makefile's all runs, when it is not all that the
    # row names
    for (i in rows[targets == "all"]) {
      cells <- strsplit(x = text[i], split = " | ", fixed = TRUE)[[1]]
      named <- tolower(
        x = strsplit(
          x = sub(pattern = " \\|$", replacement = "", x = cells[2]),
          split = ", ",
          fixed = TRUE
        )[[1]]
      )
      if (!all(named %in% rules[["all"]])) {
        text[i] <- paste0(
          cells[1],
          " | ",
          paste(rules[["all"]], collapse = ", "),
          " |"
        )
      }
    }
    drop <- rows[!(targets %in% names(x = rules))]
    if (length(x = drop) > 0L) {
      text <- text[-drop]
    }
  }
  text
}
