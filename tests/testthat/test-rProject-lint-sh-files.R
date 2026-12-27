## ---- test-rProject-lint-sh-files
lapply(
  X = 1,
  FUN = function(i,
                 text) {
    testthat::skip_on_cran()
    testthat::test_that(
      desc = paste(text, "takes the files the public run takes"),
      code = {
        root <- .TestLintProject(
          files = list(
            "a.sh" = "echo a",
            ".setup/scripts/rp" = c("#!/usr/bin/env bash", "echo rp"),
            ".setup/scripts/sh" = c("#!/bin/sh", "echo sh"),
            "inst/template/b.sh" = "echo b",
            "inst/shell/run" = c("#!/bin/bash", "echo run"),
            # not scripts: no shebang, another language, an extension
            "LICENSE" = "MIT",
            ".setup/scripts/py" = c("#!/usr/bin/env python3", "print(1)"),
            ".setup/scripts/c.txt" = c("#!/usr/bin/env bash", "echo c"),
            # never read: the clone and the library
            ".verify/d.sh" = "echo d",
            ".library/e.sh" = "echo e"
          )
        )
        testthat::expect_identical(
          object = .LintShFiles(path = root),
          expected = sort(
            x = c(
              "a.sh", ".setup/scripts/rp", ".setup/scripts/sh",
              "inst/template/b.sh", "inst/shell/run"
            )
          )
        )
        unlink(x = dirname(path = root), recursive = TRUE)
      }
    )
    testthat::test_that(
      desc = paste(text, "returns nothing in a project without scripts"),
      code = {
        root <- .TestLintProject(files = list("LICENSE" = "MIT"))
        testthat::expect_identical(
          object = .LintShFiles(path = root),
          expected = character(length = 0L)
        )
        unlink(x = dirname(path = root), recursive = TRUE)
      }
    )
  },
  text = "test-rProject-lint-sh-files"
)
