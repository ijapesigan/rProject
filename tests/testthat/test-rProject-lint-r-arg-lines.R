## ---- test-rProject-lint-r-arg-lines
lapply(
  X = 1,
  FUN = function(i,
                 text) {
    testthat::skip_on_cran()
    testthat::test_that(
      desc = paste(text, "flags two arguments on one line"),
      code = {
        root <- .TestLintProject(
          files = list(
            "R/x.R" = c(
              "y <- stats::rnorm(n = 1, mean = 0,",
              "  sd = 1)",
              "f <- function(a, b,",
              "              c) {",
              "  a",
              "}",
              "z <- paste0(",
              "  \"a\", \"b\"",
              ")"
            )
          )
        )
        rows <- .LintRArgLines(path = root)
        testthat::expect_equal(
          object = rows$line[rows$rule == "arg-lines"],
          expected = c(1L, 3L, 7L)
        )
        testthat::expect_true(
          object = grepl(
            pattern = "rnorm()",
            x = rows$message[1],
            fixed = TRUE
          )
        )
        unlink(
          x = dirname(path = root),
          recursive = TRUE
        )
      }
    )
    testthat::test_that(
      desc = paste(text, "passes what the rule allows"),
      code = {
        root <- .TestLintProject(
          files = list(
            "R/x.R" = c(
              "y <- stats::rnorm(n = 1, mean = 0, sd = 1)",
              "z <- stats::rnorm(",
              "  n = 1,",
              "  mean = 0",
              ")",
              "w <- summary(object = stats::lm(",
              "  formula = y ~ x,",
              "  data = d",
              "))",
              "m <- matrix(",
              "  data = c(",
              "    0.4, 0.1,",
              "    0.2, 0.3",
              "  ),",
              "  nrow = 2",
              ")",
              "f <- function(a,",
              "              b) {",
              "  a",
              "}",
              "g <- function(a, b) {",
              "  if (a) {",
              "    b",
              "  }",
              "}",
              "h <- stats::rnorm(",
              "  n = 1, # one draw",
              "  mean = 0",
              ")"
            )
          )
        )
        rows <- .LintRArgLines(path = root)
        testthat::expect_false(object = any(rows$rule == "arg-lines"))
        unlink(
          x = dirname(path = root),
          recursive = TRUE
        )
      }
    )
    testthat::test_that(
      desc = paste(text, "flags c() with named arguments and lambdas"),
      code = {
        root <- .TestLintProject(
          files = list(
            "R/x.R" = c(
              "v <- c(",
              "  a = 1, b = 2",
              ")",
              "l <- \\(a, b,",
              "       c) a"
            )
          )
        )
        rows <- .LintRArgLines(path = root)
        testthat::expect_equal(
          object = rows$message,
          expected = c(
            "c(): one argument per line (make style fixes .R files)",
            "function(): one argument per line (make style fixes .R files)"
          )
        )
        unlink(
          x = dirname(path = root),
          recursive = TRUE
        )
      }
    )
    testthat::test_that(
      desc = paste(text, "is quiet on code that does not parse"),
      code = {
        testthat::expect_equal(
          object = .LintRArgSpans(data = NULL),
          expected = list()
        )
        testthat::expect_equal(
          object = .LintRArgName(
            code = data.frame(
              id = 1L,
              token = "expr",
              text = ""
            ),
            kids = list("1" = 1L),
            head = 1L
          ),
          expected = "call"
        )
      }
    )
  },
  text = "test-rProject-lint-r-arg-lines"
)
