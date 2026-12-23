## ---- test-rProject-template-review
lapply(
  X = 1,
  FUN = function(i,
                 text) {
    # CI sets GITHUB_ACTIONS, where Template() writes nothing
    github_actions <- Sys.getenv(x = "GITHUB_ACTIONS")
    Sys.setenv(GITHUB_ACTIONS = "false")
    testthat::test_that(
      desc = paste(text, "a review is written with its rules and stays local"),
      code = {
        testthat::skip_on_os(os = "windows")
        path <- .TestProject(name = "Review-X", description = FALSE)
        cat(
          "type <- \"review\"\n",
          file = file.path(path, ".setup", "scripts", "project.R"),
          append = TRUE
        )
        suppressMessages(expr = Template(path = path))
        testthat::expect_true(
          object = all(
            file.exists(
              file.path(
                path,
                c(
                  "confidential/.gitignore",
                  ".claude/settings.json",
                  ".setup/review/review.dcf",
                  ".setup/latex/r1-comments-to-the-authors.tex"
                )
              )
            )
          )
        )
        testthat::expect_false(object = file.exists(file.path(path, ".sim")))
        testthat::expect_equal(
          object = .RepoInfo(path = path)$private_github,
          expected = "none"
        )
        settings <- jsonlite::fromJSON(
          txt = file.path(path, ".claude", "settings.json")
        )
        testthat::expect_true(
          object = "Read(**/confidential/**)" %in% settings$permissions$deny
        )
        suppressMessages(expr = AI(path = path))
        agents <- readLines(con = file.path(path, "AGENTS.md"))
        testthat::expect_true(object = "## Review" %in% agents)
        testthat::expect_false(object = "## Organize" %in% agents)
        testthat::expect_equal(
          object = .AIType(path = tempdir(), project = "Review-X"),
          expected = "review"
        )
        testthat::skip_if(
          condition = Sys.which(names = "make") == "",
          message = "make not found"
        )
        for (target in c("auto", "send", "share", "verify")) {
          status <- suppressWarnings(
            expr = system2(
              command = "make",
              args = c("-C", .ShellQuote(x = path), target),
              stdout = FALSE,
              stderr = FALSE
            )
          )
          testthat::expect_false(object = status == 0L)
        }
        unlink(x = dirname(path = path), recursive = TRUE)
      }
    )
    Sys.setenv(GITHUB_ACTIONS = github_actions)
  },
  text = "test-rProject-template-review"
)
