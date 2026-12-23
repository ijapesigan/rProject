## ---- test-rProject-review-index
lapply(
  X = 1,
  FUN = function(i,
                 text) {
    testthat::test_that(
      desc = paste(text, "lists the open reviews first and keeps the notes"),
      code = {
        work <- tempfile(pattern = "work")
        review <- function(name, lines) {
          path <- file.path(work, name, ".setup", "review")
          dir.create(path = path, recursive = TRUE)
          writeLines(text = lines, con = file.path(path, "review.dcf"))
        }
        review(
          name = "Review-A",
          lines = c("Venue: Journal A", "Status: done", "Round: 2")
        )
        review(
          name = "Review-B",
          lines = c("Venue: Journal | B", "Status: invited", "Round: 1")
        )
        review(
          name = "Review-C",
          lines = c("Venue: C", "Status: accepted", "Due: 2027-01-10")
        )
        dir.create(path = file.path(work, "other"))
        file <- file.path(work, "Review-index.md")
        writeLines(text = c("# Reviews", "", "my notes"), con = file)
        out <- suppressMessages(expr = ReviewIndex(work = work))
        testthat::expect_equal(
          object = out$Folder,
          expected = c("Review-C", "Review-B", "Review-A")
        )
        once <- readLines(con = file)
        testthat::expect_true(object = "my notes" %in% once)
        testthat::expect_true(
          object = any(
            grepl(pattern = "| Journal   B |", x = once, fixed = TRUE)
          )
        )
        cat("after\n", file = file, append = TRUE)
        testthat::expect_message(
          object = ReviewIndex(work = work),
          regexp = "3 reviews \\(2 open\\)"
        )
        testthat::expect_equal(
          object = readLines(con = file),
          expected = c(once, "after")
        )
        unlink(x = file.path(work, "Review-A"), recursive = TRUE)
        unlink(x = file.path(work, "Review-B"), recursive = TRUE)
        out <- suppressMessages(expr = ReviewIndex(work = work))
        testthat::expect_equal(object = nrow(x = out), expected = 1L)
        unlink(x = file.path(work, "Review-C"), recursive = TRUE)
        out <- suppressMessages(expr = ReviewIndex(work = work))
        testthat::expect_equal(object = nrow(x = out), expected = 0L)
        unlink(x = work, recursive = TRUE)
      }
    )
  },
  text = "test-rProject-review-index"
)
