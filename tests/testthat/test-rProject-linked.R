## ---- test-rProject-linked
lapply(
  X = 1,
  FUN = function(i,
                 text) {
    write <- function(root, file, lines) {
      dir.create(
        path = dirname(path = file.path(root, file)),
        showWarnings = FALSE,
        recursive = TRUE
      )
      writeLines(text = lines, con = file.path(root, file))
    }
    root <- tempfile(pattern = "linked")
    path <- file.path(root, "project")
    functions <- file.path(root, "functions")
    deps <- ".setup/r-dependencies/lib"
    write(path, file.path(deps, "lib-same.R"), "x <- 1")
    write(functions, "lib/lib-same.R", "x <- 1")
    write(path, file.path(deps, "lib-old.R"), "x <- 1")
    write(functions, "lib/lib-old.R", "x <- 2")
    write(path, file.path(deps, "lib-name.R"), "x <- 1")
    write(functions, "lib/lib-name-dot.R", "x <- 1")
    write(path, file.path(deps, "lib-gone.R"), "x <- 1")
    testthat::test_that(
      desc = paste(text, "reports the status of each file"),
      code = {
        out <- suppressMessages(
          expr = Linked(path = path, functions = functions)
        )
        status <- stats::setNames(
          object = out$status,
          nm = basename(path = out$file)
        )
        testthat::expect_identical(
          object = status[["lib-same.R"]],
          expected = "same"
        )
        testthat::expect_identical(
          object = status[["lib-old.R"]],
          expected = "differs"
        )
        testthat::expect_identical(
          object = status[["lib-name.R"]],
          expected = "name differs"
        )
        testthat::expect_identical(
          object = status[["lib-gone.R"]],
          expected = "no source"
        )
      }
    )
    testthat::test_that(
      desc = paste(text, "compares with the .verify clone of the library"),
      code = {
        # the folder functions next to the project is not read any more
        out <- suppressMessages(expr = Linked(path = path))
        testthat::expect_identical(
          object = unique(x = out$status),
          expected = "not checked"
        )
        write(root, "devel-lib/.verify/R/lib-same.R", "x <- 1")
        write(root, "devel-lib/.verify/R/lib-old.R", "x <- 2")
        out <- suppressMessages(expr = Linked(path = path))
        status <- stats::setNames(
          object = out$status,
          nm = basename(path = out$file)
        )
        testthat::expect_identical(
          object = status[["lib-same.R"]],
          expected = "same"
        )
        testthat::expect_identical(
          object = status[["lib-old.R"]],
          expected = "differs"
        )
        testthat::expect_identical(
          object = status[["lib-gone.R"]],
          expected = "no source"
        )
        unlink(x = file.path(root, "devel-lib"), recursive = TRUE)
      }
    )
    testthat::test_that(
      desc = paste(text, "stops on a folder that does not exist"),
      code = {
        testthat::expect_error(
          object = Linked(path = path, functions = file.path(root, "none")),
          regexp = "No folder "
        )
      }
    )
    testthat::test_that(
      desc = paste(text, "lists library copies in the upload lists of a log"),
      code = {
        testthat::skip_if(condition = Sys.which(names = "git") == "")
        private <- file.path(root, "private")
        dir.create(path = private)
        # a library copy and the .gitignore are regular files to upload
        copy <- file.path(deps, "lib-old.R")
        writeLines(text = "*", con = file.path(path, deps, ".gitignore"))
        section <- .LogSection(
          path = path,
          private = private,
          log = "2026-01-01-topic.md"
        )
        testthat::expect_false(
          object = any(grepl(pattern = "^### Linked", x = section))
        )
        for (file in c(copy, file.path(deps, ".gitignore"))) {
          testthat::expect_true(object = paste0("- ", file) %in% section)
        }
        unlink(x = file.path(path, deps, ".gitignore"))
      }
    )
    unlink(x = root, recursive = TRUE)
  },
  text = "test-rProject-linked"
)
