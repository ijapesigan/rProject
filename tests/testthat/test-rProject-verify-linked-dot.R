## ---- test-rProject-verify-linked-dot
lapply(
  X = 1,
  FUN = function(i,
                 text) {
    testthat::test_that(
      desc = paste(text, "compares the copies with the pushed library"),
      code = {
        work <- tempfile(pattern = "linked")
        path <- file.path(work, "proj")
        copy <- file.path(path, ".setup", "r-dependencies", "libA")
        pushed <- file.path(work, "devel-libA", ".verify", "R")
        dir.create(path = copy, recursive = TRUE)
        dir.create(path = pushed, recursive = TRUE)
        writeLines(text = "x <- 1", con = file.path(copy, "libA-foo-dot.R"))
        writeLines(text = "x <- 1", con = file.path(pushed, "libA-foo-dot.R"))
        testthat::expect_equal(
          object = .LinkedSources(path = path),
          expected = list(
            libA = normalizePath(path = pushed, winslash = "/")
          )
        )
        x <- .VerifyLinked(path = path, private = path)
        testthat::expect_equal(
          object = unname(obj = x["status"]),
          expected = "pass"
        )
        writeLines(text = "x <- 2", con = file.path(pushed, "libA-foo-dot.R"))
        x <- .VerifyLinked(path = path, private = path)
        testthat::expect_equal(
          object = unname(obj = x["status"]),
          expected = "warn"
        )
        testthat::expect_match(
          object = x[["detail"]],
          regexp = "libA/libA-foo-dot.R (differs)",
          fixed = TRUE
        )
        # a library without a .verify clone is named, not compared
        unlink(x = file.path(work, "devel-libA"), recursive = TRUE)
        x <- .VerifyLinked(path = path, private = path)
        testthat::expect_equal(
          object = unname(obj = x["status"]),
          expected = "pass"
        )
        testthat::expect_match(
          object = x[["detail"]],
          regexp = "not checked (no .verify clone): libA",
          fixed = TRUE
        )
        # the clone that verify.sh keeps is compared instead
        cloned <- file.path(work, ".clones", "cran-libA", "R")
        dir.create(path = cloned, recursive = TRUE)
        writeLines(text = "x <- 1", con = file.path(cloned, "libA-foo-dot.R"))
        x <- .VerifyLinked(path = path, private = path)
        testthat::expect_identical(
          object = x[["detail"]],
          expected = "1 files same as the pushed libraries"
        )
        unlink(x = work, recursive = TRUE)
      }
    )
  },
  text = "test-rProject-verify-linked-dot"
)
