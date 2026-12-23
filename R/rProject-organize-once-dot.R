.OrganizeOnce <- function(path,
                          type,
                          scope,
                          root,
                          check) {
  # an organize project's own files: the local rules and folders
  # (once/organize/) and the scope's table (once/organize-<scope>/),
  # each written once, when missing, and the project's after that
  written <- character(length = 0L)
  if (identical(x = type, y = "organize")) {
    sets <- "organize"
    if (length(x = scope) > 0L && nzchar(x = scope[1])) {
      scopes <- .OrganizeScopes(root = root)
      if (!(scope[1] %in% scopes)) {
        stop(
          paste0(
            "\n\nUnknown scope \"",
            scope[1],
            "\" in .setup/scripts/project.R.\nUse one of: ",
            paste(scopes, collapse = ", "),
            ".\n\n"
          ),
          call. = FALSE
        )
      }
      sets <- c(sets, paste0("organize-", scope[1]))
    }
    written <- .TemplateOnceSets(
      path = path,
      sets = sets,
      root = root,
      check = check
    )
  }
  written
}
