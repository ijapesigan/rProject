## ---- test-rProject-style-arg-lines-dot
lapply(
  X = 1,
  FUN = function(i,
                 text) {
    testthat::skip_on_cran()
    testthat::test_that(
      desc = paste(text, "puts every argument on its own line"),
      code = {
        root <- .TestLintProject(
          files = list(
            "R/x.R" = c(
              "y <- stats::rnorm(n = 1, mean = 0,",
              "  sd = 1)",
              "f <- function(a, b,",
              "              c) {",
              "  stats::rnorm(n = a, mean = b, sd = c)",
              "}",
              "m <- matrix(data = c(0.4, 0.1,",
              "  0.2, 0.3), nrow = 2)",
              "s <- \"\u00e9\"; t <- paste0(\"a\", \"b\",",
              "  \"c\")",
              "u <- paste0(\"a\",\t\"b\",",
              "  \"c\")"
            ),
            "R/RcppExports.R" = c(
              "g <- function(a, b,",
              "  c) NULL"
            )
          )
        )
        changed <- .StyleArgLines(path = root)
        testthat::expect_equal(
          object = changed,
          expected = file.path("R", "x.R")
        )
        lines <- readLines(con = file.path(root, "R", "x.R"))
        testthat::expect_equal(
          object = lines[1:14],
          expected = c(
            "y <- stats::rnorm(",
            "n = 1,",
            "mean = 0,",
            "  sd = 1",
            ")",
            "f <- function(a,",
            "              b,",
            "              c) {",
            "  stats::rnorm(n = a, mean = b, sd = c)",
            "}",
            "m <- matrix(",
            "data = c(",
            "0.4, 0.1,",
            "  0.2, 0.3"
          )
        )
        # lines with a non-ASCII character or a tab are left as they are
        testthat::expect_equal(
          object = utils::tail(
            x = lines,
            n = 4L
          ),
          expected = c(
            "s <- \"\u00e9\"; t <- paste0(\"a\", \"b\",",
            "  \"c\")",
            "u <- paste0(\"a\",\t\"b\",",
            "  \"c\")"
          )
        )
        # the fix is complete: the lint is quiet but for those lines
        rows <- .LintRArgLines(path = root)
        testthat::expect_equal(
          object = nrow(x = rows),
          expected = 2L
        )
        # and a second run changes nothing
        testthat::expect_equal(
          object = .StyleArgLines(path = root),
          expected = character(length = 0L)
        )
        testthat::expect_equal(
          object = readLines(con = file.path(root, "R", "RcppExports.R")),
          expected = c(
            "g <- function(a, b,",
            "  c) NULL"
          )
        )
        unlink(
          x = dirname(path = root),
          recursive = TRUE
        )
      }
    )
  },
  text = "test-rProject-style-arg-lines-dot"
)
