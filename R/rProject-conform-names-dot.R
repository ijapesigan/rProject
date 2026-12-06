.ConformNames <- function(path) {
  # each export has a test file named after the R file that defines it, or
  # test-<pkg>-<kebab-name>.R (the rule of make lint, .LintTestNames());
  # operators are skipped
  namespace <- file.path(path, "NAMESPACE")
  exports <- character(length = 0)
  if (file.exists(namespace)) {
    exports <- grep(
      pattern = "^export\\(",
      x = readLines(con = namespace, warn = FALSE),
      value = TRUE
    )
    exports <- gsub(
      pattern = "^export\\(\\\"?|\\\"?\\)$",
      replacement = "",
      x = exports
    )
    exports <- exports[make.names(names = exports) == exports]
  }
  if (length(x = exports) > 0L) {
    candidates <- lapply(
      X = exports,
      FUN = function(name) {
        file.path(
          "tests",
          "testthat",
          .LintTestNames(path = path, name = name)
        )
      }
    )
    missing <- !vapply(
      X = candidates,
      FUN = function(files) {
        any(file.exists(file.path(path, files)))
      },
      FUN.VALUE = logical(length = 1)
    )
    tests <- vapply(
      X = candidates,
      FUN = function(files) {
        files[1]
      },
      FUN.VALUE = character(length = 1)
    )
    .ConformRow(
      rule = "test-name",
      class = "decide",
      file = tests[missing],
      message = paste0(
        exports[missing],
        "(): no ",
        basename(path = tests[missing])
      )
    )
  } else {
    .ConformEmpty()
  }
}
