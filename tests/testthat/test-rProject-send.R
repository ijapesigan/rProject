## ---- test-rProject-send
lapply(
  X = 1,
  FUN = function(i,
                 text) {
    testthat::skip_if(condition = !nzchar(x = Sys.which(names = "git")))
    root <- tempfile(pattern = "send")
    path <- file.path(root, "proj")
    logs <- file.path(path, ".setup", "logs")
    dir.create(path = logs, recursive = TRUE)
    dir.create(path = file.path(path, "R"))
    writeLines(text = "a", con = file.path(path, "R", "a.R"))
    git <- function(dir, ...) {
      system2(
        command = "git",
        args = c(
          "-C", shQuote(string = dir),
          "-c", "user.name=t", "-c", "user.email=t@t", ...
        ),
        stdout = FALSE,
        stderr = FALSE
      )
    }
    origin <- file.path(root, "origin.git")
    system2(
      command = "git",
      args = c("init", "-q", "--bare", shQuote(string = origin)),
      stdout = FALSE,
      stderr = FALSE
    )
    private <- file.path(path, ".verify")
    system2(
      command = "git",
      args = c(
        "clone", "-q", shQuote(string = origin), shQuote(string = private)
      ),
      stdout = FALSE,
      stderr = FALSE
    )
    writeLines(text = "old", con = file.path(private, "gone.R"))
    git(private, "add", "--all")
    git(private, "commit", "-q", "-m", "first")
    git(private, "push", "-q", "-u", "origin", "HEAD")
    writeLines(
      text = c(
        "# t", "", "## Commit message", "",
        "```", "Change set", "", "- a.R", "",
        "Log: .setup/logs/2026-01-01-topic.md", "```",
        "", "## Files to update in Overleaf", "", "### New", "- R/a.R", "",
        "### Delete in Overleaf", "- gone.R"
      ),
      con = file.path(logs, "2026-01-01-topic.md")
    )
    withr::local_envvar(
      .new = c(
        GIT_AUTHOR_NAME = "t",
        GIT_AUTHOR_EMAIL = "t@t",
        GIT_COMMITTER_NAME = "t",
        GIT_COMMITTER_EMAIL = "t@t"
      )
    )
    sha <- suppressMessages(expr = Send(path = path, topic = "topic"))
    body <- system2(
      command = "git",
      args = c("-C", shQuote(string = private), "log", "-1", "--format=%B"),
      stdout = TRUE
    )
    again <- suppressMessages(
      expr = tryCatch(
        expr = Send(path = path, topic = "topic"),
        error = function(e) {
          "refused"
        }
      )
    )
    testthat::test_that(
      desc = text,
      code = {
        testthat::expect_false(object = is.na(x = sha))
        testthat::expect_true(object = file.exists(file.path(private, "R/a.R")))
        testthat::expect_false(
          object = file.exists(file.path(private, "gone.R"))
        )
        testthat::expect_equal(object = body[1], expected = "Change set")
        testthat::expect_true(
          object = "Log: .setup/logs/2026-01-01-topic.md" %in% body
        )
        # the commit is not pushed: a second Send() refuses
        testthat::expect_equal(object = again, expected = "refused")
      }
    )
    testthat::test_that(
      desc = paste(text, ".UploadMessage() reads the fix-up block"),
      code = {
        lines <- c(
          "```", "A", "```", "## Fix-up: b", "", "```", "", "B", "", "x", "```"
        )
        testthat::expect_equal(
          object = .UploadMessage(lines = lines, fixup = FALSE),
          expected = "A"
        )
        testthat::expect_equal(
          object = .UploadMessage(lines = lines, fixup = TRUE),
          expected = c("B", "", "x")
        )
      }
    )
    unlink(x = root, recursive = TRUE)
  },
  text = "test-rProject-send"
)
