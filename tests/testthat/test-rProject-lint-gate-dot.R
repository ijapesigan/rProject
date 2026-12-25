## ---- test-rProject-lint-gate-dot
lapply(
  X = 1,
  FUN = function(i,
                 text) {
    testthat::skip_on_cran()
    one <- function(linter,
                    filename = "R/a.R",
                    line_number = 3L) {
      lint <- lintr::Lint(
        filename = filename,
        line_number = line_number,
        column_number = 1L,
        type = "style",
        message = "A finding.",
        line = "x"
      )
      lint$linter <- linter
      lint
    }
    fake <- function(linter,
                     filename = "R/a.R") {
      structure(
        .Data = lapply(
          X = filename,
          FUN = function(file) {
            one(linter = linter, filename = file)
          }
        ),
        class = "lints"
      )
    }
    testthat::test_that(
      desc = paste(text, "stops on a line length finding in a package"),
      code = {
        withr::local_envvar(.new = c(LINTR_ERROR_ON_LINT = NA))
        for (type in c("cran", "rProject", "man", "talk")) {
          testthat::expect_error(
            object = .LintGate(
              lints = fake(linter = "line_length_linter"),
              type = type
            ),
            regexp = "3:1 \\[line_length_linter\\]"
          )
        }
      }
    )
    testthat::test_that(
      desc = paste(text, "stops on any other finding"),
      code = {
        withr::local_envvar(.new = c(LINTR_ERROR_ON_LINT = NA))
        for (linter in c("object_usage_linter", "commented_code_linter")) {
          testthat::expect_error(
            object = .LintGate(
              lints = fake(linter = linter),
              type = "cran"
            ),
            regexp = "1 lint finding\\(s\\) in 1 file\\(s\\)"
          )
        }
        testthat::expect_error(
          object = .LintGate(
            lints = fake(linter = "object_usage_linter"),
            type = "cran"
          ),
          regexp = "R/a.R \\(1\\)\n  3:1 \\[object_usage_linter\\] A finding."
        )
      }
    )
    testthat::test_that(
      desc = paste(text, "groups by file and caps the list"),
      code = {
        withr::local_envvar(.new = c(LINTR_ERROR_ON_LINT = NA))
        lints <- fake(
          linter = "infix_spaces_linter",
          filename = c("R/a.R", "R/b.R", "R/a.R", "R/c.R")
        )
        error <- tryCatch(
          expr = .LintGate(lints = lints, type = "cran", n = 3L),
          error = function(e) {
            conditionMessage(c = e)
          }
        )
        testthat::expect_true(
          object = grepl(
            pattern = "4 lint finding(s) in 3 file(s)",
            x = error,
            fixed = TRUE
          )
        )
        testthat::expect_true(
          object = grepl(pattern = "R/a.R (2)", x = error, fixed = TRUE)
        )
        testthat::expect_true(
          object = grepl(pattern = "R/b.R (1)", x = error, fixed = TRUE)
        )
        testthat::expect_false(
          object = grepl(pattern = "R/c.R", x = error, fixed = TRUE)
        )
        testthat::expect_true(
          object = grepl(pattern = "... and 1 more", x = error, fixed = TRUE)
        )
        listed <- gregexpr(
          pattern = "[infix_spaces_linter]",
          text = error,
          fixed = TRUE
        )
        testthat::expect_length(
          object = listed[[1L]],
          n = 3L
        )
      }
    )
    testthat::test_that(
      desc = paste(text, "does not stop on a locked copy"),
      code = {
        withr::local_envvar(.new = c(LINTR_ERROR_ON_LINT = NA))
        path <- withr::local_tempdir()
        dir.create(
          path = file.path(path, ".setup", "r-dependencies", "otherLib"),
          recursive = TRUE
        )
        dir.create(path = file.path(path, "R"))
        files <- c(
          file.path(".setup", "r-dependencies", "otherLib", "otherLib-x.R"),
          file.path("R", "otherLib-x.R"),
          file.path("R", "a.R")
        )
        for (file in files) {
          writeLines(text = "x <- 1", con = file.path(path, file))
        }
        testthat::expect_message(
          object = .LintGate(
            lints = fake(
              linter = "object_usage_linter",
              filename = "R/otherLib-x.R"
            ),
            type = "cran",
            path = path
          ),
          regexp = "1 lint finding\\(s\\) in 1 locked copy file\\(s\\)"
        )
        # lintr may give full paths
        testthat::expect_message(
          object = .LintGate(
            lints = fake(
              linter = "object_usage_linter",
              filename = file.path(path, "R", "otherLib-x.R")
            ),
            type = "cran",
            path = path
          ),
          regexp = "not counted"
        )
        # the project's own file still stops; the locked one is not listed
        error <- tryCatch(
          expr = .LintGate(
            lints = fake(
              linter = "object_usage_linter",
              filename = c("R/otherLib-x.R", "R/a.R")
            ),
            type = "cran",
            path = path
          ),
          error = function(e) {
            conditionMessage(c = e)
          }
        )
        testthat::expect_true(
          object = grepl(
            pattern = "\n1 lint finding(s) in 1 file(s)",
            x = error,
            fixed = TRUE
          )
        )
        testthat::expect_false(
          object = grepl(pattern = "R/otherLib-x.R (", x = error, fixed = TRUE)
        )
        testthat::expect_true(
          object = grepl(pattern = "not counted", x = error, fixed = TRUE)
        )
        # without the project folder, no file is exempt
        testthat::expect_error(
          object = .LintGate(
            lints = fake(
              linter = "object_usage_linter",
              filename = "R/otherLib-x.R"
            ),
            type = "cran"
          ),
          regexp = "R/otherLib-x.R \\(1\\)"
        )
      }
    )
    testthat::test_that(
      desc = paste(text, "passes no findings, other types, and the switch"),
      code = {
        withr::local_envvar(.new = c(LINTR_ERROR_ON_LINT = NA))
        testthat::expect_silent(
          object = .LintGate(
            lints = structure(.Data = list(), class = "lints"),
            type = "cran"
          )
        )
        testthat::expect_silent(
          object = .LintGate(
            lints = fake(linter = "line_length_linter"),
            type = "lib"
          )
        )
        testthat::expect_silent(
          object = .LintGate(
            lints = fake(linter = "object_usage_linter"),
            type = NULL
          )
        )
        for (value in c("false", "FALSE")) {
          withr::local_envvar(.new = c(LINTR_ERROR_ON_LINT = value))
          testthat::expect_silent(
            object = .LintGate(
              lints = fake(linter = "object_usage_linter"),
              type = "cran"
            )
          )
        }
        lints <- fake(linter = "object_usage_linter")
        testthat::expect_identical(
          object = .LintGate(lints = lints, type = "cran"),
          expected = lints
        )
      }
    )
  },
  text = "test-rProject-lint-gate-dot"
)
