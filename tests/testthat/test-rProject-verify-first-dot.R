## ---- test-rProject-verify-first-dot
lapply(
  X = 1,
  FUN = function(i,
                 text) {
    testthat::test_that(
      desc = paste(text, "lists what a first push needs, then skips it"),
      code = {
        root <- .TestProject()
        private <- file.path(dirname(path = root), "private")
        dir.create(path = file.path(private, "data"), recursive = TRUE)
        dir.create(path = file.path(root, "data"))
        copies <- file.path(root, ".setup", "r-dependencies", "lib")
        dir.create(path = copies, recursive = TRUE)
        files <- c(
          "latexmkrc", "project.Rproj", "data/kept.rda", "data/other.rda",
          "R/lib-a-dot.R", ".setup/r-dependencies/lib/lib-a-dot.R"
        )
        for (file in files) {
          writeLines(text = "local", con = file.path(root, file))
        }
        writeLines(
          text = c("#' Data", "\"kept\""),
          con = file.path(root, "R", "data.R")
        )
        out <- names(x = .VerifyChanges(path = root, private = private))
        testthat::expect_true(object = all(files[c(1:3, 6)] %in% out))
        testthat::expect_false(object = any(files[4:5] %in% out))
        for (file in files[1:3]) {
          writeLines(text = "overleaf", con = file.path(private, file))
        }
        out <- names(x = .VerifyChanges(path = root, private = private))
        testthat::expect_false(object = any(files[1:3] %in% out))
        # in the private repository only: not a deletion
        unlink(x = file.path(root, files[1:3]))
        out <- names(x = .VerifyChanges(path = root, private = private))
        testthat::expect_false(object = any(files[1:3] %in% out))
        unlink(x = dirname(path = root), recursive = TRUE)
      }
    )
  },
  text = "test-rProject-verify-first-dot"
)
