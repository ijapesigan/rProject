## ---- test-rProject-send-scan-dot
lapply(
  X = 1,
  FUN = function(i,
                 text) {
    # the fake token is built at run time, so this file is not a finding
    fake <- paste0("ghp_", strrep(x = "a", times = 36))
    root <- tempfile(pattern = "send-scan")
    dir.create(path = file.path(root, "R"), recursive = TRUE)
    writeLines(text = "a", con = file.path(root, "R", "a.R"))
    writeLines(text = c("x", fake), con = file.path(root, "R", "b.R"))
    writeLines(text = "x", con = file.path(root, ".Renviron"))
    testthat::test_that(
      desc = text,
      code = {
        # a token in a file that is not listed does not stop the send
        testthat::expect_equal(
          object = .SendScan(path = root, files = "R/a.R"),
          expected = "R/a.R"
        )
        message <- tryCatch(
          expr = .SendScan(path = root, files = c("R/a.R", "R/b.R")),
          error = conditionMessage
        )
        testthat::expect_match(
          object = message,
          regexp = "R/b.R:2 [github]",
          fixed = TRUE
        )
        # the token itself is never printed
        testthat::expect_false(
          object = grepl(pattern = fake, x = message, fixed = TRUE)
        )
        testthat::expect_error(
          object = .SendScan(path = root, files = ".Renviron"),
          regexp = "never sent"
        )
        testthat::expect_error(
          object = .SendScan(path = root, files = "x/secrets.R"),
          regexp = "never sent"
        )
      }
    )
    unlink(x = root, recursive = TRUE)
  },
  text = "test-rProject-send-scan-dot"
)
