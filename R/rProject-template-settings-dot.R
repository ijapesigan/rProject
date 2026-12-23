.TemplateSettings <- function(path) {
  # the template settings in project.R: project, type, scope, sponsor,
  # workflows, workflow_daily, workflow_title, workflow_cron, workflow_next
  # only assignments of character constants (or c() of them) are read;
  # nothing in project.R is run
  names <- c(
    "project",
    "type",
    "scope",
    "sponsor",
    "workflows",
    "workflow_daily",
    "workflow_title",
    "workflow_cron",
    "workflow_next"
  )
  settings <- list()
  project_r <- file.path(path, ".setup", "scripts", "project.R")
  if (file.exists(project_r)) {
    exprs <- tryCatch(
      expr = parse(file = project_r, keep.source = FALSE),
      error = function(e) {
        expression()
      }
    )
    for (expr in as.list(x = exprs)) {
      if (
        is.call(x = expr) &&
          identical(x = expr[[1]], y = as.name(x = "<-")) &&
          is.name(x = expr[[2]]) &&
          as.character(x = expr[[2]]) %in% names
      ) {
        value <- expr[[3]]
        constant <- is.character(x = value) || (
          is.call(x = value) &&
            identical(x = value[[1]], y = as.name(x = "c")) &&
            all(
              vapply(
                X = as.list(x = value)[-1],
                FUN = is.character,
                FUN.VALUE = logical(length = 1)
              )
            )
        )
        if (constant) {
          settings[[as.character(x = expr[[2]])]] <- as.character(
            x = eval(expr = value, envir = baseenv())
          )
        }
      }
    }
  }
  settings
}
