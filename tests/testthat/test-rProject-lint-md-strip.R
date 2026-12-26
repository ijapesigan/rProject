## ---- test-rProject-lint-md-strip
lapply(
  X = 1,
  FUN = function(i,
                 text) {
    lines <- c(
      "# T", "", "$$", "x", "+ y", "* z", "$$", "", "* a", "`+ b` c"
    )
    testthat::test_that(
      desc = paste(text, "blanks a $$ block and keeps the line numbers"),
      code = {
        out <- .LintMdStrip(lines = lines)
        testthat::expect_length(object = out, n = length(x = lines))
        testthat::expect_equal(
          object = out[3:7],
          expected = rep(x = "", times = 5L)
        )
        testthat::expect_equal(object = out[9], expected = "* a")
        testthat::expect_equal(object = out[10], expected = " c")
      }
    )
    testthat::test_that(
      desc = paste(text, "keeps the block for the math rules"),
      code = {
        out <- .LintMdStrip(lines = lines, display = FALSE)
        testthat::expect_equal(object = out[5], expected = "+ y")
      }
    )
    testthat::test_that(
      desc = paste(text, "an equation line is no bullet"),
      code = {
        testthat::skip_on_cran()
        root <- .TestLintProject(files = list("b.md" = lines[1:7]))
        rows <- .LintMdBullets(path = root)
        testthat::expect_false(object = any(rows$rule == "md-bullet"))
        unlink(x = dirname(path = root), recursive = TRUE)
      }
    )
  },
  text = "test-rProject-lint-md-strip"
)
