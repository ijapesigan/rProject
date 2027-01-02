## ---- test-rProject-template-website
lapply(
  X = 1,
  FUN = function(i,
                 text) {
    root <- system.file("template", package = "rProject", mustWork = TRUE)
    website <- file.path(root, "website")
    testthat::test_that(
      desc = paste(text, "has the shared layer, its styles, and its workflow"),
      code = {
        testthat::expect_equal(
          object = .TemplateSets()$website,
          expected = c("common", "website")
        )
        testthat::expect_equal(
          object = .TemplateSkip()$website,
          expected = .TemplateSkip()$infra
        )
        files <- .TemplateFiles(type = "website")$path
        testthat::expect_true(
          object = all(
            c(
              "Makefile",
              ".gitignore",
              ".github/workflows/website.yml",
              ".setup/scripts/clone.sh",
              ".setup/scripts/image-lock.sh",
              ".setup/scripts/send.sh",
              ".setup/scripts/verify.sh",
              "styles/psu.scss",
              "styles/psu-dark.scss"
            ) %in% files
          )
        )
        # the project's own files are never written
        testthat::expect_false(
          object = any(
            grepl(
              pattern = "^(_quarto\\.yml|.*\\.qmd|data/|scripts/|images/)",
              x = files
            )
          )
        )
        folders <- .TemplateFolders(type = "website")$folder
        testthat::expect_true(
          object = all(
            c("styles/", "images/", "_site/", ".setup/logs/") %in% folders
          )
        )
        testthat::expect_false(
          object = any(c("R/", "machines/", ".setup/latex/") %in% folders)
        )
      }
    )
    testthat::test_that(
      desc = paste(text, "has the palette of the talks, byte for byte"),
      code = {
        palette <- file.path(
          root,
          "talk",
          "dot-setup",
          "quarto",
          "scss",
          "custom.scss"
        )
        testthat::expect_identical(
          object = unname(
            obj = tools::md5sum(files = file.path(website, "styles/psu.scss"))
          ),
          expected = unname(obj = tools::md5sum(files = palette))
        )
      }
    )
    testthat::test_that(
      desc = paste(text, "the type is guessed from the name"),
      code = {
        path <- file.path(tempfile(), "site")
        dir.create(path = path, recursive = TRUE)
        for (project in c("website", "someone.github.io")) {
          testthat::expect_equal(
            object = .AIType(path = path, project = project),
            expected = "website"
          )
        }
        testthat::expect_equal(
          object = .AIType(path = path, project = "websiteTools"),
          expected = "package"
        )
        testthat::expect_equal(
          object = .TemplateTypeGuess(path = path, type = "website"),
          expected = "website"
        )
        testthat::expect_true(
          object = "## Website" %in% .AITemplate(file = "section-website.md")
        )
        unlink(x = dirname(path = path), recursive = TRUE)
      }
    )
    testthat::test_that(
      desc = paste(text, "the workflow only skips the privacy check"),
      code = {
        lines <- readLines(
          con = file.path(website, "dot-github", "workflows", "website.yml")
        )
        for (line in c(
          "        run: make website",
          "        run: make websitecheck",
          "          CHECK_PRIVACY: skip",
          "          branch: gh-pages",
          "          folder: _site"
        )) {
          testthat::expect_true(object = line %in% lines)
        }
        # the release never skips it
        makefile <- readLines(con = file.path(website, "Makefile"))
        testthat::expect_false(
          object = any(grepl(pattern = "CHECK_PRIVACY", x = makefile))
        )
        testthat::expect_true(
          object = "all: project lint website websitecheck" %in% makefile
        )
        testthat::expect_true(
          object = "release: all secretscan auto" %in% makefile
        )
      }
    )
    testthat::test_that(
      desc = paste(text, "make website stops at a warning or an error"),
      code = {
        testthat::skip_on_os(os = "windows")
        testthat::skip_if(
          condition = Sys.which(names = "make") == "",
          message = "make not found"
        )
        path <- tempfile(pattern = "website")
        dir.create(path = file.path(path, "bin"), recursive = TRUE)
        # a stand-in for quarto
        Render <- function(message,
                           status) {
          quarto <- file.path(path, "bin", "quarto")
          writeLines(
            text = c(
              "#!/bin/sh",
              paste0("echo '", message, "'"),
              paste("exit", status)
            ),
            con = quarto
          )
          Sys.chmod(paths = quarto, mode = "0755")
          suppressWarnings(
            expr = system2(
              command = "make",
              args = c(
                "-C",
                shQuote(string = path),
                "-f",
                shQuote(string = file.path(website, "Makefile")),
                "website"
              ),
              stdout = FALSE,
              stderr = FALSE,
              env = paste0(
                "PATH=",
                shQuote(
                  string = paste0(
                    file.path(path, "bin"),
                    ":",
                    Sys.getenv(x = "PATH")
                  )
                )
              )
            )
          )
        }
        testthat::expect_equal(
          object = Render(message = "Output created: _site", status = 0),
          expected = 0L
        )
        for (message in c("WARN: no such page", "Warning message:")) {
          testthat::expect_false(
            object = Render(message = message, status = 0) == 0L
          )
        }
        testthat::expect_false(
          object = Render(message = "Output created: _site", status = 1) == 0L
        )
        unlink(x = path, recursive = TRUE)
      }
    )
    testthat::test_that(
      desc = paste(text, "the rendered pages are not files to send"),
      code = {
        path <- .TestProject()
        private <- file.path(dirname(path = path), "private")
        dir.create(path = private)
        dir.create(path = file.path(path, "_site"))
        writeLines(text = "x", con = file.path(path, "_site", "index.html"))
        writeLines(text = "x", con = file.path(path, "index.qmd"))
        changes <- names(
          x = .VerifyChanges(path = path, private = private)
        )
        testthat::expect_true(
          object = any(grepl(pattern = "index\\.qmd", x = changes))
        )
        testthat::expect_false(
          object = any(grepl(pattern = "^_site/", x = changes))
        )
        unlink(x = dirname(path = path), recursive = TRUE)
      }
    )
  },
  text = "test-rProject-template-website"
)
