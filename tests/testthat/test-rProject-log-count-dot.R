## ---- test-rProject-log-count-dot
lapply(
  X = 1,
  FUN = function(i,
                 text) {
    files <- function(n) {
      paste0("R/f", seq_len(length.out = n), ".R")
    }
    count <- function(n,
                      fixup) {
      suppressMessages(
        expr = .LogCount(
          new = files(n = n),
          edited = character(length = 0L),
          delete = character(length = 0L),
          fixup = fixup
        )
      )
    }
    testthat::test_that(
      desc = paste(text, "prints the number of files by folder"),
      code = {
        testthat::expect_message(
          object = .LogCount(
            new = c("R/a.R", "R/b.R", "NEWS.md"),
            edited = ".setup/latex/bib/a.bib",
            delete = "R/c.R"
          ),
          regexp = paste0(
            "5 files listed: 3 new, 1 edited, 1 deleted\n",
            "  R/ 3, .*\\.setup/latex/ 1"
          )
        )
        testthat::expect_message(
          object = .LogCount(
            new = paste0("d", 1:12, "/a.R"),
            edited = character(length = 0L),
            delete = character(length = 0L)
          ),
          regexp = "and 2 more folders"
        )
        testthat::expect_message(
          object = .LogCount(
            new = character(length = 0L),
            edited = character(length = 0L),
            delete = character(length = 0L)
          ),
          regexp = "0 files listed"
        )
      }
    )
    testthat::test_that(
      desc = paste(text, "warns above the limit and not at it"),
      code = {
        testthat::expect_no_warning(object = count(n = 100L, fixup = FALSE))
        testthat::expect_warning(
          object = count(n = 101L, fixup = FALSE),
          regexp = "101 files \\(more than 100\\), most in R/ \\(101\\)"
        )
        testthat::expect_no_warning(object = count(n = 50L, fixup = TRUE))
        testthat::expect_warning(
          object = count(n = 51L, fixup = TRUE),
          regexp = "51 files \\(more than 50\\)"
        )
      }
    )
  },
  text = "test-rProject-log-count-dot"
)
