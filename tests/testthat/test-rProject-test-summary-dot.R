## ---- test-rProject-test-summary-dot
lapply(
  X = 1,
  FUN = function(i,
                 text) {
    testthat::test_that(
      desc = paste(text, "sums the parts and names the problems"),
      code = {
        root <- tempfile(pattern = "summary")
        dir.create(path = root)
        part <- function(file, failed, error) {
          data.frame(
            file = file,
            test = "a test",
            nb = 2L,
            passed = 2L - failed,
            failed = failed,
            skipped = FALSE,
            error = error,
            warning = 0L,
            real = 1.5,
            other = "dropped"
          )
        }
        outputs <- file.path(root, paste0("part-", 1:3, ".Rds"))
        saveRDS(
          object = part(file = "test-pkg-a.R", failed = 0L, error = FALSE),
          file = outputs[1]
        )
        results <- .TestSummary(
          outputs = outputs[1],
          seconds = 12.4,
          files = 1L
        )
        testthat::expect_equal(
          object = attr(x = results, which = "summary"),
          expected = paste0(
            "Test(): 1 parts, 1 files, 12 s: ",
            "[ FAIL 0 | WARN 0 | SKIP 0 | PASS 2 ]"
          )
        )
        testthat::expect_length(
          object = attr(x = results, which = "problems"),
          n = 0L
        )
        saveRDS(
          object = part(file = "test-pkg-b.R", failed = 1L, error = FALSE),
          file = outputs[2]
        )
        writeLines(
          text = c("one", "Execution halted"),
          con = file.path(root, "part-3.log")
        )
        results <- .TestSummary(outputs = outputs, seconds = 3, files = 3L)
        testthat::expect_equal(object = nrow(x = results), expected = 2L)
        testthat::expect_false(object = "other" %in% names(x = results))
        testthat::expect_equal(
          object = attr(x = results, which = "problems"),
          expected = c(
            "test-pkg-b.R: a test",
            "part 3 did not finish: one / Execution halted"
          )
        )
        testthat::expect_match(
          object = attr(x = results, which = "summary"),
          regexp = "FAIL 1 | WARN 0 | SKIP 0 | PASS 3 ",
          fixed = TRUE
        )
        results <- .TestSummary(outputs = outputs[3], seconds = 1, files = 1L)
        testthat::expect_equal(object = nrow(x = results), expected = 0L)
        testthat::expect_length(
          object = attr(x = results, which = "problems"),
          n = 1L
        )
        unlink(x = root, recursive = TRUE)
      }
    )
  },
  text = "test-rProject-test-summary-dot"
)
