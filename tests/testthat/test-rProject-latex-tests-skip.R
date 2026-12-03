## ---- test-rProject-latex-tests-skip
lapply(
  X = 1,
  FUN = function(i,
                 text) {
    testthat::skip_on_cran()
    scripts <- c(
      tests = "tests",
      "tests-benchmark" = file.path(".setup", "tests-benchmark"),
      "tests-external" = file.path(".setup", "tests-external")
    )
    for (script in names(x = scripts)) {
      root <- .TestProject(pattern = "latex tests skip ")
      writeLines(
        text = "Version: 1.0",
        con = file.path(root, "project.Rproj")
      )
      dir.create(path = file.path(root, ".setup", "load"), recursive = TRUE)
      writeLines(
        text = "Load <- function(x) {\n  invisible(x = NULL)\n}",
        con = file.path(root, ".setup", "load", "load.R")
      )
      folder <- file.path(root, scripts[[script]], "testthat")
      if (script != "tests") {
        folder <- file.path(root, scripts[[script]])
      }
      dir.create(path = folder, recursive = TRUE)
      writeLines(
        text = c(
          "testthat::skip_on_cran()",
          "file.create(\"ran-a.txt\")"
        ),
        con = file.path(folder, "test-a.R")
      )
      writeLines(
        text = "file.create(\"ran-b.txt\")",
        con = file.path(folder, "test-b.R")
      )
      file <- system.file(
        "template",
        "common",
        "dot-setup",
        "latex",
        "r-scripts",
        paste0(script, ".R"),
        package = "rProject"
      )
      run <- function(not_cran) {
        unlink(x = file.path(root, c("ran-a.txt", "ran-b.txt")))
        withr::with_envvar(
          new = c(NOT_CRAN = not_cran),
          code = {
            withr::with_dir(
              new = root,
              code = {
                testthat::capture_messages(
                  code = source(file = file, local = new.env())
                )
              }
            )
          }
        )
      }
      testthat::test_that(
        desc = paste(text, script, "skips a file-level skip only"),
        code = {
          messages <- run(not_cran = "false")
          testthat::expect_true(
            object = any(grepl(pattern = "Skipped test-a.R", x = messages))
          )
          testthat::expect_false(
            object = file.exists(file.path(root, "ran-a.txt"))
          )
          testthat::expect_true(
            object = file.exists(file.path(root, "ran-b.txt"))
          )
          messages <- run(not_cran = "true")
          testthat::expect_false(
            object = any(grepl(pattern = "Skipped", x = messages))
          )
          testthat::expect_true(
            object = all(
              file.exists(file.path(root, c("ran-a.txt", "ran-b.txt")))
            )
          )
        }
      )
      unlink(x = dirname(path = root), recursive = TRUE)
    }
  },
  text = "test-rProject-latex-tests-skip"
)
