## ---- test-rProject-send-listed-dot
lapply(
  X = 1,
  FUN = function(i,
                 text) {
    testthat::skip_if(condition = !nzchar(x = Sys.which(names = "git")))
    withr::local_envvar(
      .new = c(
        GIT_AUTHOR_NAME = "t",
        GIT_AUTHOR_EMAIL = "t@t",
        GIT_COMMITTER_NAME = "t",
        GIT_COMMITTER_EMAIL = "t@t"
      )
    )
    # a log with the given bullets under "New", sent and then verified
    send <- function(new,
                     none) {
      x <- .TestClone()
      on.exit(expr = unlink(x = x$root, recursive = TRUE), add = TRUE)
      x$write(file = "R/b.R")
      x$write(file = "none.R")
      x$write(file = ".sim/output/p1/r1.txt")
      log <- "2026-01-01-topic.md"
      x$write(
        file = file.path(".setup", "logs", log),
        text = c(
          "# t", "", "## Commit message", "", "```text", "Change set", "",
          paste0("Log: .setup/logs/", log), "```", "",
          "## Files in this change set", "", "### New", new,
          paste0("- .setup/logs/", log), "", "### Edited", none, "",
          "### Delete", none
        )
      )
      said <- testthat::capture_messages(
        code = {
          sha <- Send(path = x$path, topic = "topic")
        }
      )
      checks <- suppressMessages(
        expr = suppressWarnings(
          expr = Verify(path = x$path, log = log, error = FALSE)
        )
      )
      list(
        sha = sha,
        said = said,
        files = x$git("show", "--name-only", "--format="),
        listed = checks$status[checks$check == "Listed files"]
      )
    }
    testthat::test_that(
      desc = paste(text, "reads none and (none) as an empty list"),
      code = {
        for (none in c("- none", "- None.", "- (none)")) {
          out <- send(new = c("- R/b.R", "- none.R"), none = none)
          testthat::expect_false(object = is.na(x = out$sha))
          testthat::expect_setequal(
            object = out$files,
            expected = c("R/b.R", "none.R", ".setup/logs/2026-01-01-topic.md")
          )
          testthat::expect_equal(object = out$listed, expected = "pass")
        }
      }
    )
    testthat::test_that(
      desc = paste(text, "leaves out the run output that an old log lists"),
      code = {
        out <- send(
          new = c("- R/b.R", "- .sim/output/p1/r1.txt"),
          none = "- (none)"
        )
        testthat::expect_false(
          object = any(grepl(pattern = "^\\.sim/", x = out$files))
        )
        testthat::expect_true(
          object = any(
            grepl(pattern = "not sent: 1 listed file", x = out$said)
          )
        )
        testthat::expect_equal(object = out$listed, expected = "pass")
      }
    )
  },
  text = "test-rProject-send-listed-dot"
)
