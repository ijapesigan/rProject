## ---- test-rProject-log-base-dot
lapply(
  X = 1,
  FUN = function(i,
                 text) {
    testthat::skip_if(condition = Sys.which(names = "git") == "")
    root <- tempfile(pattern = "logbase")
    path <- file.path(root, "proj")
    private <- file.path(path, ".verify")
    index <- file.path(path, ".setup", "logs", "index.md")
    dir.create(path = dirname(path = index), recursive = TRUE)
    dir.create(path = file.path(private, "R"), recursive = TRUE)
    git <- function(...) {
      system2(
        command = "git",
        args = c(
          "-C", shQuote(string = private),
          "-c", "user.name=t", "-c", "user.email=t@t", ...
        ),
        stdout = TRUE,
        stderr = FALSE
      )
    }
    rows <- function(commits) {
      writeLines(
        text = c(
          "| Date | Commit | Log | Summary | Verified |",
          "|---|---|---|---|---|",
          paste0("| 2026-01-01 | ", commits, " | a.md | A | ok |")
        ),
        con = index
      )
    }
    git("init", "-q")
    writeLines(text = "a", con = file.path(private, "R", "a b.R"))
    git("add", "--all")
    git("commit", "-q", "-m", "first")
    first <- git("rev-parse", "--short", "HEAD")
    writeLines(text = "b", con = file.path(private, "R", "b.R"))
    git("add", "--all")
    git("commit", "-q", "-m", "second")
    second <- git("rev-parse", "HEAD")
    testthat::test_that(
      desc = paste(text, "NULL without a recorded push"),
      code = {
        testthat::expect_null(
          object = .LogBase(path = path, private = private)
        )
        rows(commits = c("(pending)", "(Overleaf)", "0000000"))
        testthat::expect_null(
          object = .LogBase(path = path, private = private)
        )
        testthat::expect_null(object = .LogBase(path = path, private = NULL))
      }
    )
    testthat::test_that(
      desc = paste(text, "the files of the newest recorded push"),
      code = {
        rows(commits = first)
        testthat::expect_equal(
          object = .LogBase(path = path, private = private),
          expected = "R/a b.R"
        )
        # newest first; a pending row and an unknown commit are passed over
        rows(commits = c("(pending)", "0000000", second, first))
        testthat::expect_setequal(
          object = .LogBase(path = path, private = private),
          expected = c("R/a b.R", "R/b.R")
        )
      }
    )
    unlink(x = root, recursive = TRUE)
  },
  text = "test-rProject-log-base-dot"
)
