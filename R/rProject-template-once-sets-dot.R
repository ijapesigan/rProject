.TemplateOnceSets <- function(path,
                              sets,
                              root,
                              check) {
  # the files of once/<set>/ of the template root, each written once, when
  # missing, and the project's after that
  written <- character(length = 0L)
  for (set in sets) {
    source <- file.path(root, "once", set)
    files <- list.files(
      path = source,
      all.files = TRUE,
      recursive = TRUE,
      no.. = TRUE
    )
    for (file in files) {
      # a path component "dot-x" is stored for ".x"
      target <- paste(
        sub(
          pattern = "^dot-",
          replacement = ".",
          x = strsplit(x = file, split = "/", fixed = TRUE)[[1]]
        ),
        collapse = "/"
      )
      if (!file.exists(file.path(path, target))) {
        written <- c(written, target)
        if (!check) {
          dir.create(
            path = dirname(path = file.path(path, target)),
            showWarnings = FALSE,
            recursive = TRUE
          )
          file.copy(
            from = file.path(source, file),
            to = file.path(path, target)
          )
        }
      }
    }
  }
  written
}
