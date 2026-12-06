## ---- test-rProject-lint-r-exports
lapply(
  X = 1,
  FUN = function(i,
                 text) {
    testthat::skip_on_cran()
    testthat::test_that(
      desc = paste(text, "flags an export without docs or a test"),
      code = {
        root <- .TestLintProject(
          files = list(
            NAMESPACE = "export(FooBar)",
            "man/FooBar.Rd" = "\\alias{FooBar}"
          )
        )
        rows <- .LintRExports(path = root)
        testthat::expect_equal(object = nrow(x = rows), expected = 3L)
        unlink(x = dirname(path = root), recursive = TRUE)
      }
    )
    testthat::test_that(
      desc = paste(text, "passes a documented and tested export"),
      code = {
        root <- .TestLintProject(
          files = list(
            NAMESPACE = "export(FooBar)",
            "man/FooBar.Rd" = c(
              "\\alias{FooBar}",
              "\\value{x}",
              "\\examples{x}"
            ),
            "tests/testthat/test-testProject-foo-bar.R" = "x <- 1"
          )
        )
        rows <- .LintRExports(path = root)
        testthat::expect_equal(object = nrow(x = rows), expected = 0L)
        unlink(x = dirname(path = root), recursive = TRUE)
      }
    )
    testthat::test_that(
      desc = paste(text, "takes the test name from the defining R file"),
      code = {
        rd <- c("\\alias{SimSSMVARFixed}", "\\value{x}", "\\examples{x}")
        root <- .TestLintProject(
          files = list(
            NAMESPACE = "export(SimSSMVARFixed)",
            "man/SimSSMVARFixed.Rd" = rd,
            "R/testProject-sim-ssm-var-fixed.R" = c(
              "SimSSMVARFixed <- function(x) {",
              "  x",
              "}"
            ),
            "tests/testthat/test-testProject-sim-ssm-var-fixed.R" = "x <- 1"
          )
        )
        testthat::expect_equal(
          object = .LintTestNames(path = root, name = "SimSSMVARFixed"),
          expected = c(
            "test-testProject-sim-ssm-var-fixed.R",
            "test-testProject-sim-ssmvar-fixed.R"
          )
        )
        rows <- .LintRExports(path = root)
        testthat::expect_equal(object = nrow(x = rows), expected = 0L)
        unlink(
          x = file.path(
            root,
            "tests",
            "testthat",
            "test-testProject-sim-ssm-var-fixed.R"
          )
        )
        rows <- .LintRExports(path = root)
        testthat::expect_true(
          object = grepl(
            pattern = "no test-testProject-sim-ssm-var-fixed.R",
            x = rows$message,
            fixed = TRUE
          )
        )
        unlink(x = dirname(path = root), recursive = TRUE)
      }
    )
    testthat::test_that(
      desc = paste(text, "flags an export without an .Rd"),
      code = {
        root <- .TestLintProject(
          files = list(
            NAMESPACE = "export(FooBar)",
            "tests/testthat/test-testProject-foo-bar.R" = "x <- 1"
          )
        )
        rows <- .LintRExports(path = root)
        testthat::expect_equal(object = nrow(x = rows), expected = 1L)
        testthat::expect_true(
          object = grepl(pattern = "no .Rd", x = rows$message, fixed = TRUE)
        )
        unlink(x = dirname(path = root), recursive = TRUE)
      }
    )
    testthat::test_that(
      desc = paste(text, "handles an exported operator"),
      code = {
        root <- .TestLintProject(
          files = list(
            NAMESPACE = "export(\"%||%\")",
            "man/or-null.Rd" = c(
              "\\alias{\\%||\\%}",
              "\\value{x}",
              "\\examples{x}"
            )
          )
        )
        rows <- .LintRExports(path = root)
        testthat::expect_equal(object = nrow(x = rows), expected = 0L)
        unlink(x = dirname(path = root), recursive = TRUE)
      }
    )
  },
  text = "test-rProject-lint-r-exports"
)
