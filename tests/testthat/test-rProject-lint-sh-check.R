## ---- test-rProject-lint-sh-check
lapply(
  X = 1,
  FUN = function(i,
                 text) {
    testthat::skip_on_cran()
    testthat::skip_on_os(os = "windows")
    testthat::test_that(
      desc = paste(text, "reads shellcheck's findings"),
      code = {
        root <- .TestLintProject(
          files = list("a.sh" = c("#!/usr/bin/env bash", "echo $x"))
        )
        # a stand-in, so the test does not depend on the image
        bin <- tempfile(pattern = "bin")
        dir.create(path = bin)
        stub <- file.path(bin, "shellcheck")
        writeLines(
          text = c(
            "#!/bin/sh",
            "shift 2",
            "echo \"$1:2:6: note: Double quote to prevent globbing. [SC2086]\""
          ),
          con = stub
        )
        Sys.chmod(paths = stub, mode = "755")
        old <- Sys.getenv(x = "PATH")
        Sys.setenv(PATH = paste(bin, old, sep = .Platform$path.sep))
        withr::local_envvar(.new = c(LINTR_ERROR_ON_LINT = NA))
        rows <- .LintShCheck(path = root)
        withr::local_envvar(.new = c(LINTR_ERROR_ON_LINT = "false"))
        soft <- .LintShCheck(path = root)
        Sys.setenv(PATH = old)
        testthat::expect_identical(object = rows$file, expected = "a.sh")
        testthat::expect_identical(object = rows$line, expected = 2L)
        testthat::expect_identical(object = rows$rule, expected = "sh-check")
        # the gate: a finding stops Lint(), unless it is switched off
        testthat::expect_identical(object = rows$level, expected = "error")
        testthat::expect_identical(object = soft$level, expected = "warning")
        unlink(x = bin, recursive = TRUE)
        unlink(x = dirname(path = root), recursive = TRUE)
      }
    )
    testthat::test_that(
      desc = paste(text, "reports nothing without shellcheck"),
      code = {
        root <- .TestLintProject(files = list("a.sh" = "echo $x"))
        old <- Sys.getenv(x = "PATH")
        Sys.setenv(PATH = tempfile(pattern = "none"))
        testthat::expect_message(
          object = rows <- .LintShCheck(path = root),
          regexp = "no shellcheck in this image"
        )
        Sys.setenv(PATH = old)
        testthat::expect_identical(object = nrow(x = rows), expected = 0L)
        unlink(x = dirname(path = root), recursive = TRUE)
      }
    )
    testthat::test_that(
      desc = paste(text, "checks each file in its own call"),
      code = {
        root <- .TestLintProject(
          files = list(
            "a.sh" = "#!/usr/bin/env bash",
            "inst/b.sh" = "#!/usr/bin/env bash"
          )
        )
        bin <- tempfile(pattern = "bin")
        dir.create(path = bin)
        stub <- file.path(bin, "shellcheck")
        # one finding per call, whatever the number of files
        writeLines(
          text = c(
            "#!/bin/sh",
            "shift 2",
            "echo \"$1:1:1: note: $# file(s). [SC0000]\""
          ),
          con = stub
        )
        Sys.chmod(paths = stub, mode = "755")
        old <- Sys.getenv(x = "PATH")
        Sys.setenv(PATH = paste(bin, old, sep = .Platform$path.sep))
        rows <- .LintShCheck(path = root)
        Sys.setenv(PATH = old)
        testthat::expect_identical(
          object = rows$file,
          expected = c("a.sh", "inst/b.sh")
        )
        testthat::expect_identical(
          object = rows$message,
          expected = rep(x = "1 file(s). [SC0000]", times = 2L)
        )
        unlink(x = bin, recursive = TRUE)
        unlink(x = dirname(path = root), recursive = TRUE)
      }
    )
  },
  text = "test-rProject-lint-sh-check"
)
