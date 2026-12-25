## ---- test-rProject-lint-gate-stale-dot
lapply(
  X = 1,
  FUN = function(i,
                 text) {
    root <- tempfile()
    dir.create(path = root)
    on.exit(
      expr = unlink(x = root, recursive = TRUE),
      add = TRUE
    )
    testthat::test_that(
      desc = paste(text, "is FALSE without a path or a DESCRIPTION"),
      code = {
        testthat::expect_false(object = .LintGateStale(path = NULL))
        testthat::expect_false(object = .LintGateStale(path = root))
      }
    )
    testthat::test_that(
      desc = paste(text, "is TRUE for a package that is not installed"),
      code = {
        writeLines(
          text = c("Package: notInstalledAnywhere", "Version: 0.0.1"),
          con = file.path(root, "DESCRIPTION")
        )
        testthat::expect_true(object = .LintGateStale(path = root))
      }
    )
    testthat::test_that(
      desc = paste(text, "compares the installed version"),
      code = {
        version <- as.character(x = utils::packageVersion(pkg = "utils"))
        writeLines(
          text = c("Package: utils", paste("Version:", version)),
          con = file.path(root, "DESCRIPTION")
        )
        testthat::expect_false(object = .LintGateStale(path = root))
        writeLines(
          text = c("Package: utils", "Version: 0.0.0.1"),
          con = file.path(root, "DESCRIPTION")
        )
        testthat::expect_true(object = .LintGateStale(path = root))
      }
    )
  },
  text = "test-rProject-lint-gate-stale-dot"
)
