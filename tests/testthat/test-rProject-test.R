## ---- test-rProject-test
lapply(
  X = 1,
  FUN = function(i,
                 text) {
    testthat::test_that(
      desc = paste(text, "reports a folder without tests"),
      code = {
        root <- tempfile(pattern = "test")
        dir.create(path = root)
        testthat::expect_message(
          object = out <- Test(path = root),
          regexp = "no test files"
        )
        testthat::expect_null(object = out)
        unlink(x = root, recursive = TRUE)
      }
    )
    testthat::test_that(
      desc = paste(text, "runs the files in parts and stops on a failure"),
      code = {
        .SkipSlow()
        testthat::skip_on_os(os = "windows")
        cache <- tempfile(pattern = "cache")
        old <- Sys.getenv(x = "R_USER_CACHE_DIR", unset = NA)
        Sys.setenv(R_USER_CACHE_DIR = cache)
        on.exit(
          expr = if (is.na(x = old)) {
            Sys.unsetenv(x = "R_USER_CACHE_DIR")
          } else {
            Sys.setenv(R_USER_CACHE_DIR = old)
          },
          add = TRUE
        )
        root <- file.path(tempfile(pattern = "test"), "pkgParts")
        dir.create(
          path = file.path(root, "tests", "testthat"),
          recursive = TRUE
        )
        dir.create(path = file.path(root, "R"))
        writeLines(
          text = c(
            "Package: pkgParts",
            "Title: Parts",
            "Version: 0.0.1",
            "Description: A package to test Test().",
            "License: MIT + file LICENSE",
            "Encoding: UTF-8"
          ),
          con = file.path(root, "DESCRIPTION")
        )
        writeLines(
          text = "exportPattern(\"^[[:alpha:]]+\")",
          con = file.path(root, "NAMESPACE")
        )
        writeLines(
          text = "Foo <- function() 1",
          con = file.path(root, "R", "pkgParts-foo.R")
        )
        for (name in c("a", "b", "c")) {
          writeLines(
            text = paste0(
              "testthat::test_that(\"",
              name,
              "\", { testthat::expect_equal(Foo(), 1) })"
            ),
            con = file.path(
              root,
              "tests",
              "testthat",
              paste0("test-pkgParts-", name, ".R")
            )
          )
        }
        testthat::expect_message(
          object = out <- Test(path = root, parts = 2L),
          regexp = "2 parts, 3 files.*FAIL 0 .* PASS 3 "
        )
        testthat::expect_equal(object = nrow(x = out), expected = 3L)
        testthat::expect_message(
          object = Test(path = root, parts = 2L, filter = "-a$"),
          regexp = "1 parts, 1 files"
        )
        testthat::expect_message(
          object = Test(path = root, parts = 2L, installed = TRUE),
          regexp = "FAIL 0 .* PASS 3 "
        )
        writeLines(
          text = paste0(
            "testthat::test_that(\"d\", ",
            "{ testthat::expect_equal(Foo(), 2) })"
          ),
          con = file.path(root, "tests", "testthat", "test-pkgParts-d.R")
        )
        testthat::expect_error(
          object = suppressMessages(expr = Test(path = root, parts = 2L)),
          regexp = "FAIL 1 .*test-pkgParts-d.R: d"
        )
        unlink(x = dirname(path = root), recursive = TRUE)
        unlink(x = cache, recursive = TRUE)
      }
    )
  },
  text = "test-rProject-test"
)
