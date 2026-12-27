## ---- test-rProject-lint-ci-pin-sh
lapply(
  X = 1,
  FUN = function(i,
                 text) {
    testthat::skip_on_cran()
    testthat::skip_on_os(os = "windows")
    workflow <- function(version = NULL) {
      c(
        "      -",
        "        name: Run ShellCheck",
        "        uses: ludeeus/action-shellcheck@2.0.0",
        if (!is.null(x = version)) {
          c("        with:", paste0("          version: ", version))
        }
      )
    }
    # a stand-in for the image's shellcheck, at version 0.11.0
    stub <- function() {
      bin <- tempfile(pattern = "bin")
      dir.create(path = bin)
      writeLines(
        text = c(
          "#!/bin/sh",
          "echo 'ShellCheck - shell script analysis tool'",
          "echo 'version: 0.11.0'"
        ),
        con = file.path(bin, "shellcheck")
      )
      Sys.chmod(paths = file.path(bin, "shellcheck"), mode = "755")
      bin
    }
    run <- function(version) {
      root <- .TestLintProject(
        files = list(
          ".github/workflows/shellcheck.yml" = workflow(version = version)
        )
      )
      bin <- stub()
      withr::local_envvar(
        .new = c(
          PATH = paste(bin, Sys.getenv(x = "PATH"), sep = .Platform$path.sep)
        )
      )
      rows <- .LintCiPin(path = root)
      unlink(x = bin, recursive = TRUE)
      unlink(x = dirname(path = root), recursive = TRUE)
      rows
    }
    testthat::test_that(
      desc = paste(text, "passes the version of the image"),
      code = {
        testthat::expect_identical(
          object = nrow(x = run(version = "v0.11.0")),
          expected = 0L
        )
      }
    )
    testthat::test_that(
      desc = paste(text, "flags another version"),
      code = {
        rows <- run(version = "v0.10.0")
        testthat::expect_identical(object = rows$rule, expected = "ci-pin")
        testthat::expect_identical(object = rows$line, expected = 5L)
        testthat::expect_match(
          object = rows$message,
          regexp = "ShellCheck 0.10.0 in the workflow, 0.11.0 in the image",
          fixed = TRUE
        )
      }
    )
    testthat::test_that(
      desc = paste(text, "flags a workflow without a version"),
      code = {
        rows <- run(version = NULL)
        testthat::expect_identical(object = rows$line, expected = 3L)
        testthat::expect_match(
          object = rows$message,
          regexp = "no `version:`",
          fixed = TRUE
        )
      }
    )
    testthat::test_that(
      desc = paste(text, "compares nothing without shellcheck"),
      code = {
        root <- .TestLintProject(
          files = list(
            ".github/workflows/shellcheck.yml" = workflow(version = NULL)
          )
        )
        withr::local_envvar(.new = c(PATH = tempfile(pattern = "none")))
        testthat::expect_null(object = .LintCiPinSh(path = root))
        unlink(x = dirname(path = root), recursive = TRUE)
      }
    )
    testthat::test_that(
      desc = paste(text, "the templates pin one version, the image's"),
      code = {
        root <- system.file("template", package = "rProject")
        testthat::skip_if(condition = !nzchar(x = root))
        files <- list.files(
          path = root,
          pattern = "^shellcheck\\.yml$",
          recursive = TRUE,
          full.names = TRUE
        )
        pins <- vapply(
          X = files,
          FUN = function(file) {
            lines <- readLines(con = file, warn = FALSE)
            testthat::expect_true(
              object = any(grepl(pattern = "^\\s*severity: style$", x = lines))
            )
            sub(
              pattern = "^\\s*version:\\s*v?",
              replacement = "",
              x = grep(pattern = "^\\s*version:", x = lines, value = TRUE)[1L]
            )
          },
          FUN.VALUE = character(length = 1L),
          USE.NAMES = FALSE
        )
        testthat::expect_gt(object = length(x = pins), expected = 0L)
        testthat::expect_identical(
          object = unique(x = pins),
          expected = pins[1L]
        )
        # a CI runner has a shellcheck of its own, at another version
        testthat::skip_if(
          condition = !nzchar(
            x = Sys.getenv(
              x = "APPTAINER_NAME",
              unset = Sys.getenv(x = "SINGULARITY_NAME")
            )
          ),
          message = "not in an Apptainer image"
        )
        testthat::skip_if(
          condition = !nzchar(x = Sys.which(names = "shellcheck")),
          message = "no shellcheck in this image"
        )
        image <- system2(
          command = "shellcheck",
          args = "--version",
          stdout = TRUE
        )
        testthat::expect_identical(
          object = sub(
            pattern = "^version: *",
            replacement = "",
            x = grep(pattern = "^version:", x = image, value = TRUE)
          ),
          expected = pins[1L]
        )
      }
    )
  },
  text = "test-rProject-lint-ci-pin-sh"
)
