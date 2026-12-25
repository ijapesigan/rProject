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
    writeLines(text = "fit", con = file.path(private, "keep.Rds"))
    writeLines(text = ".setup/logs/", con = file.path(private, ".gitignore"))
    git(private, "add", "--all")
    git(private, "commit", "-q", "-m", "first")
    git(private, "push", "-q", "-u", "origin", "HEAD")
    writeLines(
      text = c(
        "# t", "", "## Commit message", "",
        "```", "Change set", "", "- a.R", "",
        "Log: .setup/logs/2026-01-01-topic.md", "```",
        "", "## Files to update in Overleaf", "", "### New", "- R/a.R",
        "- .setup/logs/2026-01-01-topic.md", "",
        "### Missing here (not sent; the private repository keeps them)",
        "- keep.Rds", "",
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
    # a token in a listed file: nothing is copied or committed
    writeLines(
      text = paste0("ghp_", strrep(x = "a", times = 36)),
      con = file.path(path, "R", "a.R")
    )
    secret <- tryCatch(
      expr = suppressMessages(expr = Send(path = path, topic = "topic")),
      error = conditionMessage
    )
    untouched <- !file.exists(file.path(private, "R", "a.R"))
    writeLines(text = "a", con = file.path(path, "R", "a.R"))
    said <- testthat::capture_messages(
      code = {
        sha <- Send(path = path, topic = "topic")
      }
    )
    body <- system2(
      command = "git",
      args = c("-C", shQuote(string = private), "log", "-1", "--format=%B"),
      stdout = TRUE
    )
    sent <- system2(
      command = "git",
      args = c(
        "-C", shQuote(string = private),
        "show", "--name-only", "--format="
      ),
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
        testthat::expect_match(object = secret, regexp = "Possible secrets")
        testthat::expect_true(object = untouched)
        testthat::expect_false(object = is.na(x = sha))
        testthat::expect_true(object = file.exists(file.path(private, "R/a.R")))
        testthat::expect_false(
          object = file.exists(file.path(private, "gone.R"))
        )
        # a file listed as missing here stays; a deletion is named
        testthat::expect_true(
          object = file.exists(file.path(private, "keep.Rds"))
        )
        testthat::expect_true(
          object = any(grepl(pattern = "deletes: gone.R", x = said))
        )
        testthat::expect_equal(object = body[1], expected = "Change set")
        # the log is sent although the .gitignore lists its folder
        testthat::expect_setequal(
          object = sent,
          expected = c(".setup/logs/2026-01-01-topic.md", "R/a.R", "gone.R")
        )
        testthat::expect_true(
          object = "Log: .setup/logs/2026-01-01-topic.md" %in% body
        )
        # the commit is not pushed: a second Send() refuses
        testthat::expect_equal(object = again, expected = "refused")
      }
    )
    testthat::test_that(
      desc = paste(text, ".SendMessage() reads the fix-up block"),
      code = {
        lines <- c(
          "```", "A", "```", "## Fix-up: b", "", "```", "", "B", "", "x", "```"
        )
        testthat::expect_equal(
          object = .SendMessage(lines = lines, fixup = FALSE),
          expected = "A"
        )
        testthat::expect_equal(
          object = .SendMessage(lines = lines, fixup = TRUE),
          expected = c("B", "", "x")
        )
      }
    )
    testthat::test_that(
      desc = paste(text, "a bare fence and a named one read the same"),
      code = {
        bare <- c(
          "# t", "", "## Commit message", "", "```", "A", "", "- a",
          "", "Log: .setup/logs/l.md", "```", "",
          "## Files in this change set", "", "### New", "- R/a.R", "",
          "## Fix-up: b", "", "```", "B", "", "x", "```", "",
          "### Files in this change set", "", "#### Edited", "- R/b.R"
        )
        named <- bare
        named[c(5L, 20L)] <- "```text"
        for (fixup in c(FALSE, TRUE)) {
          testthat::expect_equal(
            object = .SendMessage(lines = named, fixup = fixup),
            expected = .SendMessage(lines = bare, fixup = fixup)
          )
          testthat::expect_equal(
            object = .SendSubject(lines = named, fixup = fixup),
            expected = .SendSubject(lines = bare, fixup = fixup)
          )
        }
        testthat::expect_equal(
          object = .SendMessage(lines = named, fixup = FALSE),
          expected = c("A", "", "- a", "", "Log: .setup/logs/l.md")
        )
        testthat::expect_equal(
          object = .SendSubject(lines = named, fixup = TRUE),
          expected = "B"
        )
        # the file list of each push, found by its subject
        files <- function(lines, subject) {
          log_file <- tempfile(fileext = ".md")
          writeLines(text = lines, con = log_file)
          out <- .VerifyLogFiles(
            log_file = log_file,
            project = "p",
            subject = subject
          )$file
          unlink(x = log_file)
          out
        }
        for (lines in list(bare, named)) {
          testthat::expect_equal(
            object = files(lines = lines, subject = "A"),
            expected = "R/a.R"
          )
          testthat::expect_equal(
            object = files(lines = lines, subject = "B"),
            expected = "R/b.R"
          )
        }
      }
    )
    unlink(x = root, recursive = TRUE)
  },
  text = "test-rProject-send"
)
