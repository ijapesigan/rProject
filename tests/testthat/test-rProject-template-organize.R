## ---- test-rProject-template-organize
lapply(
  X = 1,
  FUN = function(i,
                 text) {
    root <- system.file("template", package = "rProject", mustWork = TRUE)
    template <- list(type = "organize", root = root)
    testthat::test_that(
      desc = paste(text, "has the inbox folders and the private files"),
      code = {
        testthat::skip_on_os(os = "windows")
        folders <- .TemplateFolders(type = "organize")
        testthat::expect_true(
          object = all(
            c("inbox/", "hold/", "tables/") %in% folders$folder[folders$create]
          )
        )
        testthat::expect_true(object = ".setup/organize/" %in% folders$folder)
        testthat::expect_false(object = "R/" %in% folders$folder)
        testthat::expect_false(object = ".setup/cv/" %in% folders$folder)
        files <- .TemplateFiles(type = "organize")$path
        testthat::expect_true(
          object = all(c("Makefile", ".gitignore") %in% files)
        )
        testthat::expect_true(object = "inbox/.gitignore" %in% files)
        path <- .TestProject()
        file.copy(
          from = file.path(root, "organize", "dot-gitignore"),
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
                .ShellQuote(x = file.path(root, "organize", "Makefile")),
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
  text = "test-rProject-template-organize"
)
