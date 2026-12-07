## ---- test-rProject-template-cv
lapply(
  X = 1,
  FUN = function(i,
                 text) {
    root <- system.file("template", package = "rProject", mustWork = TRUE)
    template <- list(type = "cv", root = root)
    testthat::test_that(
      desc = paste(text, "the data folder is private and not exported"),
      code = {
        testthat::skip_on_os(os = "windows")
        folders <- .TemplateFolders(type = "cv")
        testthat::expect_true(
          object = folders$private[folders$folder == ".setup/cv/"]
        )
        testthat::expect_false(object = "R/" %in% folders$folder)
        path <- .TestProject()
        file.copy(
          from = file.path(root, "cv", "dot-gitignore"),
          to = file.path(path, ".gitignore")
        )
        testthat::expect_equal(
          object = nrow(
            x = .ConformGitignore(path = path, template = template)
          ),
          expected = 0L
        )
        unlink(x = dirname(path = path), recursive = TRUE)
      }
    )
    testthat::test_that(
      desc = paste(text, "make auto, release, and clone refuse"),
      code = {
        testthat::skip_on_os(os = "windows")
        testthat::skip_if(
          condition = Sys.which(names = "make") == "",
          message = "make not found"
        )
        for (target in c("auto", "release", "clone")) {
          status <- suppressWarnings(
            expr = system2(
              command = "make",
              args = c(
                "-f",
                .ShellQuote(x = file.path(root, "cv", "Makefile")),
                target
              ),
              stdout = FALSE,
              stderr = FALSE
            )
          )
          testthat::expect_false(object = status == 0L)
        }
      }
    )
  },
  text = "test-rProject-template-cv"
)
