## ---- test-rProject-profile
lapply(
  X = 1,
  FUN = function(i,
                 text) {
    state <- .TestState()
    testthat::test_that(
      desc = paste(text, "writes .Rprofile for a package"),
      code = {
        root <- .TestProject(pattern = "project with space ")
        Profile(path = root, project = "testProject")
        profile <- readLines(con = file.path(root, ".Rprofile"))
        testthat::expect_true(
          object = any(grepl(
            pattern = "Sys.setenv(PROJECT = \"testProject\")",
            x = profile,
            fixed = TRUE
          ))
        )
        testthat::expect_true(
          object = any(grepl(pattern = "^\\.libPaths\\(", x = profile))
        )
        testthat::expect_true(
          object = any(
            grepl(pattern = "options(repos", x = profile, fixed = TRUE)
          )
        )
        # the file is valid R
        testthat::expect_silent(
          object = parse(file = file.path(root, ".Rprofile"))
        )
        unlink(x = dirname(path = root), recursive = TRUE)
      }
    )
    testthat::test_that(
      desc = paste(text, "puts .library first without a DESCRIPTION"),
      code = {
        # lib-*, docker-*, and the CV have none
        root <- .TestProject(description = FALSE)
        Profile(path = root, project = "testProject")
        profile <- readLines(con = file.path(root, ".Rprofile"))
        libs <- grep(
          pattern = "^\\.libPaths\\(",
          x = profile,
          value = TRUE
        )
        testthat::expect_length(object = libs, n = 1)
        testthat::expect_match(
          object = libs,
          regexp = "^\\.libPaths\\((c\\()?\"[^\"]*/\\.library\""
        )
        unlink(x = dirname(path = root), recursive = TRUE)
      }
    )
    .TestRestore(state = state)
  },
  text = "test-rProject-profile"
)
