## ---- test-rProject-template-grant
lapply(
  X = 1,
  FUN = function(i,
                 text) {
    # CI sets GITHUB_ACTIONS, where Template() writes nothing
    github_actions <- Sys.getenv(x = "GITHUB_ACTIONS")
    Sys.setenv(GITHUB_ACTIONS = "false")
    grant <- function(sponsor) {
      path <- .TestProject(name = "grant-nih-r21-x", description = FALSE)
      cat(
        "type <- \"grant\"\n",
        paste0("sponsor <- \"", sponsor, "\"\n"),
        file = file.path(path, ".setup", "scripts", "project.R"),
        append = TRUE
      )
      path
    }
    testthat::test_that(
      desc = paste(text, "an NIH grant is written with its rules"),
      code = {
        testthat::skip_on_os(os = "windows")
        path <- grant(sponsor = "nih")
        suppressMessages(expr = Template(path = path))
        testthat::expect_true(
          object = all(
            file.exists(
              file.path(
                path,
                ".setup",
                c(
                  "grant/grant.dcf",
                  "grant/limits.tsv",
                  "grant/ai-use.md",
                  "grant/forms/.gitignore",
                  "grant/optional/introduction.Rtex",
                  "latex/research-strategy.Rtex",
                  "latex/preamble/grant-preamble.tex",
                  "scripts/send.sh"
                )
              )
            )
          )
        )
        # the private repository is named, the public one is none
        info <- .RepoInfo(path = path)
        testthat::expect_equal(
          object = info$private_github,
          expected = "jeksterslab-psu/grant-nih-r21-x"
        )
        testthat::expect_true(object = attr(x = info, which = "public_none"))
        suppressMessages(expr = AI(path = path))
        agents <- readLines(con = file.path(path, "AGENTS.md"))
        testthat::expect_true(
          object = all(c("## Grant", "### NIH") %in% agents)
        )
        testthat::expect_equal(
          object = .AIType(path = tempdir(), project = "grant-nih-r21-x"),
          expected = "grant"
        )
        # a second run keeps the project's own files
        dcf <- file.path(path, ".setup", "grant", "grant.dcf")
        writeLines(text = "Sponsor: edited", con = dcf)
        suppressMessages(expr = Template(path = path))
        testthat::expect_equal(
          object = readLines(con = dcf),
          expected = "Sponsor: edited"
        )
        testthat::skip_if(
          condition = Sys.which(names = "make") == "",
          message = "make not found"
        )
        for (target in c("auto", "release", "clone")) {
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
    testthat::test_that(
      desc = paste(text, "stops on an unknown sponsor"),
      code = {
        path <- grant(sponsor = "no-such-sponsor")
        testthat::expect_error(
          object = suppressMessages(expr = Template(path = path)),
          regexp = "Unknown sponsor"
        )
        unlink(x = dirname(path = path), recursive = TRUE)
      }
    )
    Sys.setenv(GITHUB_ACTIONS = github_actions)
  },
  text = "test-rProject-template-grant"
)
