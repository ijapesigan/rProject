## ---- test-rProject-log
lapply(
  X = 1,
  FUN = function(i,
                 text) {
    testthat::skip_if(condition = Sys.which(names = "git") == "")
    write <- function(root, file, text) {
      dir.create(
        path = dirname(path = file.path(root, file)),
        showWarnings = FALSE,
        recursive = TRUE
      )
      writeLines(text = text, con = file.path(root, file))
    }
    root <- tempfile(pattern = "log")
    path <- file.path(root, "proj")
    private <- file.path(path, ".verify")
    # the private repository has foo.R and old.R
    write(root = private, file = "R/foo.R", text = "Foo <- function() 1")
    write(root = private, file = "R/old.R", text = "Old <- function() 1")
    # neither is a deletion, though both are missing locally
    write(root = private, file = ".setup/repo/private.md", text = "owner/repo")
    write(root = private, file = ".setup/todo/todo.txt", text = "TODO")
    # marks are uploaded; other figures are generated
    write(root = path, file = ".setup/latex/figures/psu/mark.txt", text = "m")
    write(root = path, file = ".setup/latex/figures/pdf/plot.txt", text = "p")
    write(root = path, file = ".setup/todo/local.txt", text = "the user's")
    # gone.R was deleted locally
    write(root = private, file = "R/gone.R", text = "Gone <- function() 1")
    # a script that is gone is a deletion; results and data are not
    stage <- ".setup/data-analysis"
    fit <- file.path(stage, "results", "a", "fit.Rds")
    write(root = private, file = file.path(stage, "gone.R"), text = "x <- 1")
    write(root = private, file = fit, text = "fit")
    write(root = private, file = file.path(stage, "old.csv"), text = "1")
    write(root = private, file = ".setup/data-raw/raw.csv", text = "1")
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
    git("init", "-q")
    git("add", "--all")
    git("commit", "-q", "-m", "first")
    # the index of the project records that push
    write(
      root = path,
      file = ".setup/logs/index.md",
      text = c(
        "# Log index",
        "",
        "| Date | Commit | Log | Summary | Verified |",
        "|---|---|---|---|---|",
        paste0(
          "| 2026-01-01 | ",
          git("rev-parse", "--short", "HEAD"),
          " | 2026-01-01-first.md | First | ok |"
        )
      )
    )
    # pushed later from another machine, or added in Overleaf: never here
    write(root = private, file = "R/later.R", text = "Later <- function() 1")
    write(root = private, file = "doc/mine.tex", text = "the user's")
    git("add", "--all")
    git("commit", "-q", "-m", "second")
    # locally foo.R changed and bar.R is new
    write(root = path, file = "R/foo.R", text = "Foo <- function() 2")
    write(root = path, file = "R/old.R", text = "Old <- function() 1")
    write(root = path, file = "R/bar.R", text = "Bar <- function() 1")
    write(root = path, file = "NAMESPACE", text = "export(Foo)")
    write(
      root = path,
      file = file.path(".setup", "ai", "specs", "2026-01-01-topic.md"),
      text = "# Spec: topic"
    )
    log_file <- suppressMessages(
      expr = Log(
        path = path,
        topic = "topic",
        summary = "rProject 9.9.9: a summary"
      )
    )
    log <- basename(path = log_file)
    lines <- readLines(con = log_file)
    section <- .VerifyLogFiles(log_file = log_file, project = "proj")
    testthat::test_that(
      desc = paste(text, "writes the template"),
      code = {
        testthat::expect_true(object = "rProject 9.9.9: a summary" %in% lines)
        testthat::expect_true(
          object = paste0("Log: .setup/logs/", log) %in% lines
        )
        testthat::expect_true(object = "| (pending) | | |" %in% lines)
        # the block of the commit message names its language (md-fence),
        # and Send() reads it
        block <- which(x = lines == "## Commit message") + 2L
        testthat::expect_equal(object = lines[block], expected = "```text")
        testthat::expect_equal(
          object = lines[block + 1L],
          expected = "rProject 9.9.9: a summary"
        )
        testthat::expect_equal(
          object = .SendSubject(lines = lines, fixup = FALSE),
          expected = "rProject 9.9.9: a summary"
        )
        testthat::expect_true(
          object = "Spec: .setup/ai/specs/2026-01-01-topic.md" %in% lines
        )
      }
    )
    testthat::test_that(
      desc = paste(text, "lists new and edited files, skipping generated ones"),
      code = {
        upload <- section$file[section$action == "send"]
        testthat::expect_true(
          object = all(
            c(
              "R/bar.R",
              "R/foo.R",
              file.path(".setup", "logs", log),
              file.path(".setup", "logs", "index.md")
            ) %in% upload
          )
        )
        testthat::expect_false(object = "R/old.R" %in% upload)
        testthat::expect_false(object = "NAMESPACE" %in% upload)
        testthat::expect_false(
          object = any(grepl(pattern = "^\\.verify", x = upload))
        )
      }
    )
    testthat::test_that(
      desc = paste(text, "lists figures/psu/ and leaves out .setup/todo/"),
      code = {
        upload <- section$file[section$action == "send"]
        testthat::expect_true(
          object = ".setup/latex/figures/psu/mark.txt" %in% upload
        )
        testthat::expect_false(
          object = ".setup/latex/figures/pdf/plot.txt" %in% upload
        )
        testthat::expect_false(
          object = any(grepl(pattern = "^\\.setup/todo/", x = upload))
        )
      }
    )
    testthat::test_that(
      desc = paste(
        text,
        "lists files deleted locally under Delete"
      ),
      code = {
        testthat::expect_setequal(
          object = section$file[section$action == "delete"],
          expected = c("R/gone.R", file.path(stage, "gone.R"))
        )
      }
    )
    testthat::test_that(
      desc = paste(text, "does not delete a file only the repository has"),
      code = {
        only <- c("R/later.R", "doc/mine.tex")
        testthat::expect_false(object = any(only %in% section$file))
        heading <- grep(
          pattern = "^### Only in the private repository \\(not sent",
          x = lines
        )
        testthat::expect_length(object = heading, n = 1L)
        testthat::expect_true(object = all(paste("-", only) %in% lines))
        testthat::expect_lt(
          object = heading,
          expected = max(which(x = lines == "### Delete"))
        )
        # without a recorded push, nothing is known to be deleted here
        index <- file.path(path, ".setup", "logs", "index.md")
        kept <- readLines(con = index)
        writeLines(text = kept[1:4], con = index)
        none <- .LogSection(path = path, private = private, log = log)
        testthat::expect_equal(
          object = none[which(x = none == "### Delete") + 1L],
          expected = "- (none)"
        )
        testthat::expect_true(object = "- R/gone.R" %in% none)
        # one that the log confirms under "Delete" stays there
        confirmed <- .LogSection(
          path = path,
          private = private,
          log = log,
          confirmed = "R/later.R"
        )
        testthat::expect_gt(
          object = which(x = confirmed == "- R/later.R"),
          expected = which(x = confirmed == "### Delete")
        )
        writeLines(text = kept, con = index)
      }
    )
    testthat::test_that(
      desc = paste(text, "adds a pending row to the index"),
      code = {
        index <- readLines(con = file.path(path, ".setup", "logs", "index.md"))
        testthat::expect_true(
          object = any(
            grepl(
              pattern = paste0("(pending) | ", log),
              x = index,
              fixed = TRUE
            )
          )
        )
      }
    )
    testthat::test_that(
      desc = paste(text, "refuses to overwrite and updates the lists"),
      code = {
        testthat::expect_error(
          object = Log(path = path, topic = "topic"),
          regexp = "already exists"
        )
        write(root = path, file = "R/baz.R", text = "Baz <- function() 1")
        suppressMessages(
          expr = Log(path = path, topic = "topic", update = TRUE)
        )
        lines <- readLines(con = log_file)
        testthat::expect_true(object = "- R/baz.R" %in% lines)
        testthat::expect_true(object = "rProject 9.9.9: a summary" %in% lines)
        testthat::expect_equal(
          object = sum(lines == "## Files in this change set"),
          expected = 1L
        )
      }
    )
    testthat::test_that(
      desc = paste(text, "lists missing results and data apart"),
      code = {
        heading <- grep(pattern = "^### Missing here \\(not sent", x = lines)
        testthat::expect_length(object = heading, n = 1L)
        testthat::expect_true(
          object = all(
            paste(
              "-",
              c(fit, file.path(stage, "old.csv"), ".setup/data-raw/raw.csv")
            ) %in% lines
          )
        )
        testthat::expect_false(object = fit %in% section$file)
      }
    )
    testthat::test_that(
      desc = paste(text, "an update keeps a confirmed deletion"),
      code = {
        now <- readLines(con = log_file)
        now <- c(now[now != paste("-", fit)], paste("-", fit))
        last <- max(which(x = now == "### Delete"))
        now <- append(
          x = now[-length(x = now)],
          values = paste("-", fit),
          after = last
        )
        writeLines(text = now, con = log_file)
        suppressMessages(
          expr = Log(path = path, topic = "topic", update = TRUE)
        )
        listed <- .VerifyLogFiles(log_file = log_file, project = "proj")
        testthat::expect_true(
          object = fit %in% listed$file[listed$action == "delete"]
        )
        testthat::expect_false(
          object = file.path(stage, "old.csv") %in% listed$file
        )
      }
    )
    testthat::test_that(
      desc = paste(text, "stops on a file over the Overleaf limits"),
      code = {
        big <- file.path(path, "R", "big.R")
        writeLines(
          text = rep(x = strrep(x = "a", times = 70L), times = 31000L),
          con = big
        )
        testthat::expect_error(
          object = Log(path = path, topic = "topic", update = TRUE),
          regexp = "Over the Overleaf limits.*R/big.R"
        )
        unlink(x = big)
      }
    )
    testthat::test_that(
      desc = paste(text, "writes TODO without a clone"),
      code = {
        other <- file.path(root, "other")
        dir.create(path = other)
        file <- suppressMessages(expr = Log(path = other, topic = "x"))
        testthat::expect_true(object = "- TODO" %in% readLines(con = file))
      }
    )
    unlink(x = root, recursive = TRUE)
  },
  text = "test-rProject-log"
)
