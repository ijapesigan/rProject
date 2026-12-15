## ---- test-rProject-spec
lapply(
  X = 1,
  FUN = function(i,
                 text) {
    root <- tempfile(pattern = "spec")
    dir.create(path = root)
    file <- suppressMessages(
      expr = Spec(
        path = root,
        topic = "new-thing",
        title = "A new thing"
      )
    )
    testthat::test_that(
      desc = paste(text, "writes the template"),
      code = {
        lines <- readLines(con = file)
        testthat::expect_equal(
          object = basename(path = file),
          expected = paste0(format(x = Sys.Date()), "-new-thing.md")
        )
        testthat::expect_equal(
          object = lines[1],
          expected = "# Spec: A new thing"
        )
        testthat::expect_equal(
          object = lines[3],
          expected = paste0("Date: ", format(x = Sys.Date()), ". Status: draft")
        )
        testthat::expect_true(
          object = all(
            c("## Problem", "## Design", "## Files", "## Acceptance") %in%
              lines
          )
        )
      }
    )
    testthat::test_that(
      desc = paste(text, "does not overwrite"),
      code = {
        testthat::expect_error(
          object = Spec(path = root, topic = "new-thing"),
          regexp = "already exists"
        )
      }
    )
    unlink(x = root, recursive = TRUE)
  },
  text = "test-rProject-spec"
)
