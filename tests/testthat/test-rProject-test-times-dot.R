## ---- test-rProject-test-times-dot
lapply(
  X = 1,
  FUN = function(i,
                 text) {
    testthat::test_that(
      desc = paste(text, "writes, reads, and keeps the times"),
      code = {
        file <- file.path(tempfile(pattern = "times"), "times.tsv")
        testthat::expect_length(object = .TestTimes(file = file), n = 0L)
        .TestTimes(
          file = file,
          results = data.frame(
            file = c("test-pkg-a.R", "test-pkg-a.R", "test-pkg-b.R"),
            real = c(1, 2, 5)
          )
        )
        testthat::expect_equal(
          object = .TestTimes(file = file),
          expected = c("pkg-a" = 3, "pkg-b" = 5)
        )
        times <- .TestTimes(
          file = file,
          results = data.frame(file = "test-pkg-b.R", real = 7)
        )
        testthat::expect_equal(
          object = times,
          expected = c("pkg-a" = 3, "pkg-b" = 7)
        )
        unlink(x = dirname(path = file), recursive = TRUE)
      }
    )
  },
  text = "test-rProject-test-times-dot"
)
