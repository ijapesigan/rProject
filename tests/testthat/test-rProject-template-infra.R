## ---- test-rProject-template-infra
lapply(
  X = 1,
  FUN = function(i,
                 text) {
    root <- system.file("template", package = "rProject", mustWork = TRUE)
    template <- list(type = "infra", root = root)
    testthat::test_that(
      desc = paste(text, "has the shared layer and its own folders"),
      code = {
        testthat::skip_on_os(os = "windows")
        testthat::expect_equal(
          object = .TemplateSets()$infra,
          expected = c("common", "infra")
        )
        folders <- .TemplateFolders(type = "infra")
        testthat::expect_true(
          object = all(
            c("machines/", "doc/", ".setup/logs/", ".verify/") %in%
              folders$folder
          )
        )
        created <- folders$folder[folders$create]
        testthat::expect_false(
          object = any(c("machines/", "doc/") %in% created)
        )
        testthat::expect_false(object = "R/" %in% folders$folder)
        testthat::expect_false(object = "inbox/" %in% folders$folder)
        files <- .TemplateFiles(type = "infra")$path
        testthat::expect_true(
          object = all(
            c(
              "Makefile",
              ".gitignore",
              ".setup/scripts/send.sh",
              ".setup/scripts/verify.sh"
            ) %in% files
          )
        )
        # the shared layer only: no preamble, knitr scripts, load.R, or
        # texHelper of the common set (.TemplateSkip())
        testthat::expect_false(
          object = any(
            grepl(
              pattern = "^\\.setup/(latex|load|r-miscellaneous)/",
              x = files
            )
          )
        )
        testthat::expect_false(
          object = any(
            c(".setup/latex/", ".setup/load/", "detritus/") %in%
              folders$folder
          )
        )
        testthat::expect_true(
          object = ".setup/latex/preamble/preamble.tex" %in%
            .TemplateFiles(type = "organize")$path
        )
        # doc/ holds the design document: only its build files are ignored
        ignore <- readLines(con = file.path(root, "infra", "dot-gitignore"))
        testthat::expect_false(object = "/doc/" %in% ignore)
        testthat::expect_true(object = "doc/*.aux" %in% ignore)
        path <- .TestProject()
        file.copy(
          from = file.path(root, "infra", "dot-gitignore"),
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
      desc = paste(text, "the type is guessed from home- and has its section"),
      code = {
        path <- file.path(tempfile(), "home-test")
        dir.create(path = path, recursive = TRUE)
        testthat::expect_equal(
          object = .AIType(path = path, project = "home-test"),
          expected = "infra"
        )
        testthat::expect_equal(
          object = .TemplateTypeGuess(path = path, type = "infra"),
          expected = "infra"
        )
        testthat::expect_true(
          object = any(
            grepl(
              pattern = "^## Infra$",
              x = .AITemplate(file = "section-infra.md")
            )
          )
        )
        written <- .InfraOnce(
          path = path,
          type = "infra",
          root = root,
          check = TRUE
        )
        testthat::expect_true(
          object = all(
            c(
              ".setup/repo/public-github.md",
              ".setup/repo/private-github.md"
            ) %in% written
          )
        )
        testthat::expect_length(
          object = .InfraOnce(
            path = path,
            type = "cran",
            root = root,
            check = TRUE
          ),
          n = 0L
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
                .ShellQuote(x = file.path(root, "infra", "Makefile")),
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
  text = "test-rProject-template-infra"
)
