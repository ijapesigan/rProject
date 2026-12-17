## ---- test-rProject-organize-once-dot
lapply(
  X = 1,
  FUN = function(i,
                 text) {
    root <- system.file("template", package = "rProject", mustWork = TRUE)
    testthat::test_that(
      desc = paste(text, "writes the local files and the scope's table once"),
      code = {
        testthat::expect_setequal(
          object = .OrganizeScopes(root = root),
          expected = c("cran", "docker", "lib", "man", "talk")
        )
        path <- .TestProject(description = FALSE)
        testthat::expect_equal(
          object = .OrganizeOnce(
            path = path,
            type = "cv",
            scope = "man",
            root = root,
            check = FALSE
          ),
          expected = character(length = 0L)
        )
        planned <- .OrganizeOnce(
          path = path,
          type = "organize",
          scope = "man",
          root = root,
          check = TRUE
        )
        testthat::expect_setequal(
          object = planned,
          expected = c(
            ".setup/organize/local.md",
            ".setup/organize/folders.tsv",
            "tracker.tsv"
          )
        )
        testthat::expect_false(
          object = file.exists(file.path(path, "tracker.tsv"))
        )
        written <- .OrganizeOnce(
          path = path,
          type = "organize",
          scope = "man",
          root = root,
          check = FALSE
        )
        testthat::expect_setequal(object = written, expected = planned)
        testthat::expect_true(
          object = file.exists(
            file.path(path, ".setup", "organize", "local.md")
          )
        )
        # the project's after that: never overwritten
        writeLines(text = "mine", con = file.path(path, "tracker.tsv"))
        testthat::expect_equal(
          object = .OrganizeOnce(
            path = path,
            type = "organize",
            scope = "man",
            root = root,
            check = FALSE
          ),
          expected = character(length = 0L)
        )
        testthat::expect_equal(
          object = readLines(con = file.path(path, "tracker.tsv")),
          expected = "mine"
        )
        # no scope: the local files only
        bare <- .TestProject(description = FALSE)
        testthat::expect_setequal(
          object = .OrganizeOnce(
            path = bare,
            type = "organize",
            scope = NULL,
            root = root,
            check = TRUE
          ),
          expected = c(
            ".setup/organize/local.md",
            ".setup/organize/folders.tsv"
          )
        )
        testthat::expect_error(
          object = .OrganizeOnce(
            path = bare,
            type = "organize",
            scope = "nope",
            root = root,
            check = TRUE
          ),
          regexp = "Unknown scope"
        )
        unlink(x = dirname(path = path), recursive = TRUE)
        unlink(x = dirname(path = bare), recursive = TRUE)
      }
    )
  },
  text = "test-rProject-organize-once-dot"
)
