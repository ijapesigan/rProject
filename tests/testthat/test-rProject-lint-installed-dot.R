## ---- test-rProject-lint-installed-dot
lapply(
  X = 1,
  FUN = function(i,
                 text) {
    root <- tempfile()
    dir.create(path = file.path(root, "R"), recursive = TRUE)
    on.exit(
      expr = unlink(x = root, recursive = TRUE),
      add = TRUE
    )
    testthat::test_that(
      desc = paste(text, "is silent without a DESCRIPTION or a copy"),
      code = {
        testthat::expect_silent(object = .LintInstalled(path = root))
        writeLines(
          text = c("Package: notInstalledAnywhere", "Version: 0.0.1"),
          con = file.path(root, "DESCRIPTION")
        )
        testthat::expect_silent(object = .LintInstalled(path = root))
      }
    )
    testthat::test_that(
      desc = paste(text, "names a function that the copy lacks"),
      code = {
        writeLines(
          text = c("Package: utils", "Version: 0.0.1"),
          con = file.path(root, "DESCRIPTION")
        )
        writeLines(
          text = c("head <- function(x) {", "  x", "}", "object <- 1"),
          con = file.path(root, "R", "a.R")
        )
        writeLines(
          text = "broken <- function(",
          con = file.path(root, "R", "b.R")
        )
        testthat::expect_silent(object = .LintInstalled(path = root))
        writeLines(
          text = c(".NotInUtils <- function(x) {", "  x", "}"),
          con = file.path(root, "R", "c.R")
        )
        testthat::expect_message(
          object = missing_functions <- .LintInstalled(path = root),
          regexp = "make installlint"
        )
        testthat::expect_identical(
          object = missing_functions,
          expected = ".NotInUtils"
        )
      }
    )
  },
  text = "test-rProject-lint-installed-dot"
)
