## ---- test-rProject-conform-gitignore-dot
lapply(
  X = 1,
  FUN = function(i,
                 text) {
    template <- list(
      type = "man",
      root = system.file("template", package = "rProject")
    )
    testthat::test_that(
      desc = paste(text, "writes a missing file, accepts the template's"),
      code = {
        # git check-ignore --stdin, as in .PublicExport(): make runs on Linux
        testthat::skip_on_os(os = "windows")
        root <- .TestProject()
        rows <- .ConformGitignore(path = root, template = template)
        testthat::expect_equal(object = rows$file, expected = ".gitignore")
        testthat::expect_equal(object = rows$class, expected = "fix")
        writeLines(
          text = .ConformDefault(path = root, file = ".gitignore"),
          con = file.path(root, ".gitignore")
        )
        testthat::expect_equal(
          object = nrow(
            x = .ConformGitignore(path = root, template = template)
          ),
          expected = 0L
        )
        unlink(x = dirname(path = root), recursive = TRUE)
      }
    )
    testthat::test_that(
      desc = paste(text, "names the private folders that are not excluded"),
      code = {
        # git check-ignore --stdin, as in .PublicExport(): make runs on Linux
        testthat::skip_on_os(os = "windows")
        root <- .TestProject()
        lines <- .ConformDefault(path = root, file = ".gitignore")
        writeLines(
          text = setdiff(x = lines, y = c(".setup/todo/", ".setup/repo/")),
          con = file.path(root, ".gitignore")
        )
        rows <- .ConformGitignore(path = root, template = template)
        testthat::expect_equal(object = nrow(x = rows), expected = 2L)
        testthat::expect_equal(
          object = unique(x = rows$class),
          expected = "decide"
        )
        testthat::expect_true(
          object = any(
            grepl(pattern = ".setup/todo/", x = rows$message, fixed = TRUE)
          )
        )
        unlink(x = dirname(path = root), recursive = TRUE)
      }
    )
  },
  text = "test-rProject-conform-gitignore-dot"
)
