## ---- test-rProject-make-project
lapply(
  X = 1,
  FUN = function(i,
                 text) {
    script <- system.file(
      "template",
      "common",
      "dot-setup",
      "scripts",
      "make-project.R",
      package = "rProject"
    )
    testthat::skip_if_not(condition = file.exists(script))
    # the function that chooses the rProject to install, out of the script
    # (the script itself installs, so it is not sourced)
    calls <- parse(file = script)
    found <- vapply(
      X = calls,
      FUN = function(x) {
        is.call(x = x) && length(x = x) == 3L &&
          identical(x = as.character(x = x[[2]]), y = "rproject_choose")
      },
      FUN.VALUE = logical(length = 1)
    )
    env <- new.env()
    eval(expr = calls[[which(x = found)[1]]], envir = env)
    choose <- env$rproject_choose
    testthat::test_that(
      desc = paste(text, "a lock is kept, and a newer rProject is named"),
      code = {
        out <- choose(
          upgrade = FALSE,
          locked = "a",
          installed = "b",
          head = "d"
        )
        testthat::expect_equal(object = out$target, expected = "a")
        testthat::expect_true(object = out$newer)
        out <- choose(
          upgrade = FALSE,
          locked = "a",
          installed = "a",
          head = "a"
        )
        testthat::expect_false(object = out$newer)
        out <- choose(upgrade = FALSE, locked = "a", installed = NA, head = NA)
        testthat::expect_equal(object = out$target, expected = "a")
        testthat::expect_false(object = out$newer)
      }
    )
    testthat::test_that(
      desc = paste(text, "without a lock the installed rProject stays"),
      code = {
        out <- choose(upgrade = FALSE, locked = NA, installed = "b", head = "c")
        testthat::expect_equal(object = out$target, expected = "b")
        testthat::expect_true(object = out$newer)
        out <- choose(upgrade = FALSE, locked = NA, installed = NA, head = "c")
        testthat::expect_equal(object = out$target, expected = "c")
        testthat::expect_false(object = out$newer)
        out <- choose(upgrade = FALSE, locked = NA, installed = NA, head = NA)
        testthat::expect_true(object = is.na(x = out$target))
      }
    )
    testthat::test_that(
      desc = paste(text, "an upgrade takes the newest, with or without a lock"),
      code = {
        out <- choose(upgrade = TRUE, locked = "a", installed = "b", head = "c")
        testthat::expect_equal(object = out$target, expected = "c")
        testthat::expect_false(object = out$newer)
        out <- choose(upgrade = TRUE, locked = NA, installed = "b", head = "c")
        testthat::expect_equal(object = out$target, expected = "c")
        # GitHub not reached: the installed one stays
        out <- choose(upgrade = TRUE, locked = "a", installed = "b", head = NA)
        testthat::expect_equal(object = out$target, expected = "b")
      }
    )
  },
  text = "test-rProject-make-project"
)
