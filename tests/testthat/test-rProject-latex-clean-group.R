## ---- test-rProject-latex-clean-group
lapply(
  X = 1,
  FUN = function(i,
                 text) {
    testthat::skip_on_cran()
    chars <- strsplit(x = "{a{b}\\}c}d[e]", split = "")[[1]]
    testthat::test_that(
      desc = paste(text, "finds the closing brace, skipping escapes"),
      code = {
        testthat::expect_equal(
          object = .LatexCleanGroup(chars = chars, start = 1L),
          expected = 9L
        )
        testthat::expect_equal(
          object = .LatexCleanGroup(
            chars = chars,
            start = 11L,
            open = "[",
            close = "]"
          ),
          expected = 13L
        )
      }
    )
    testthat::test_that(
      desc = paste(text, "stops on a missing or unbalanced group"),
      code = {
        testthat::expect_error(
          object = .LatexCleanGroup(chars = chars, start = 2L),
          regexp = "expected"
        )
        testthat::expect_error(
          object = .LatexCleanGroup(
            chars = strsplit(x = "{a{b}", split = "")[[1]],
            start = 1L
          ),
          regexp = "unbalanced"
        )
      }
    )
  },
  text = "test-rProject-latex-clean-group"
)
