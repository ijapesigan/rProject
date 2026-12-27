## ---- test-rProject-test-files-dot
lapply(
  X = 1,
  FUN = function(i,
                 text) {
    testthat::test_that(
      desc = paste(text, "lists and filters the test files"),
      code = {
        root <- tempfile(pattern = "files")
        dir.create(
          path = file.path(root, "tests", "testthat"),
          recursive = TRUE
        )
        files <- c("test-pkg-b.R", "test-pkg-a.R", "test.R", "helper-pkg.R")
        for (name in files) {
          writeLines(
            text = "1",
            con = file.path(root, "tests", "testthat", name)
          )
        }
        testthat::expect_equal(
          object = .TestFiles(path = root),
          expected = c("pkg-a", "pkg-b", "test")
        )
        testthat::expect_equal(
          object = .TestFiles(path = root, filter = "-b$"),
          expected = "pkg-b"
        )
        unlink(x = root, recursive = TRUE)
      }
    )
  },
  text = "test-rProject-test-files-dot"
)
