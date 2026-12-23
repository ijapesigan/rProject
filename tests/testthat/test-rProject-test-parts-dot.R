## ---- test-rProject-test-parts-dot
lapply(
  X = 1,
  FUN = function(i,
                 text) {
    testthat::test_that(
      desc = paste(text, "balances the parts by time"),
      code = {
        groups <- .TestParts(
          files = c("a", "b", "c", "d"),
          times = c(a = 10, b = 4, c = 3, d = 3),
          parts = 2L
        )
        testthat::expect_equal(
          object = groups,
          expected = list("a", c("b", "c", "d"))
        )
      }
    )
    testthat::test_that(
      desc = paste(text, "gives a file without a time the median"),
      code = {
        groups <- .TestParts(
          files = c("a", "b", "new"),
          times = c(a = 2, b = 6, gone = 100),
          parts = 2L
        )
        testthat::expect_equal(
          object = groups,
          expected = list("b", c("new", "a"))
        )
        groups <- .TestParts(
          files = c("a", "b", "c"),
          times = numeric(length = 0),
          parts = 8L
        )
        testthat::expect_equal(
          object = groups,
          expected = list("a", "b", "c")
        )
      }
    )
  },
  text = "test-rProject-test-parts-dot"
)
