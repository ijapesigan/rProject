## ---- test-rProject-log-older-dot
lapply(
  X = 1,
  FUN = function(i,
                 text) {
    testthat::skip_if(condition = !nzchar(x = Sys.which(names = "git")))
    x <- .TestClone()
    data <- ".setup/data-private/raw.csv"
    known <- ".setup/data-private/known.csv"
    x$write(file = known, dir = x$private)
    x$git("add", "--all", "--force")
    x$git("commit", "-q", "-m", "data")
    x$git("push", "-q")
    x$write(file = known, text = "changed")
    x$write(file = data)
    log_file <- suppressMessages(expr = Log(path = x$path, topic = "topic"))
    log <- basename(path = log_file)
    before <- .LogOlder(
      path = x$path,
      private = x$private,
      log = log,
      files = "R/a.R"
    )
    lists <- function() {
      out <- .VerifyLogFiles(log_file = log_file, project = "proj")
      out$file[out$action == "send"]
    }
    first <- lists()
    first_lines <- readLines(con = log_file)
    # the user confirms: the line moves under "New"
    lines <- first_lines[first_lines != paste("-", data)]
    lines <- append(
      x = lines,
      values = paste("-", data),
      after = which(x = lines == "### New")
    )
    writeLines(text = lines, con = log_file)
    suppressMessages(
      expr = Log(path = x$path, topic = "topic", update = TRUE)
    )
    confirmed <- lists()
    # the push of the log, then a fix-up
    x$write(
      file = file.path(".setup", "logs", log),
      text = readLines(con = log_file),
      dir = x$private
    )
    x$git("add", "--all", "--force")
    x$git("commit", "-q", "-m", "push")
    x$write(file = "R/old.R")
    x$write(file = "R/fix.R")
    Sys.setFileTime(
      path = file.path(x$path, "R", "old.R"),
      time = Sys.time() - 3600
    )
    Sys.setFileTime(
      path = file.path(x$path, "R", "fix.R"),
      time = Sys.time() + 3600
    )
    suppressMessages(
      expr = FixUp(path = x$path, topic = "topic", summary = "Fix")
    )
    fix <- .VerifyLogFiles(
      log_file = log_file,
      project = "proj",
      subject = "Fix"
    )$file
    lines <- readLines(con = log_file)
    unlisted <- .VerifyUnlisted(
      path = x$path,
      private = x$private,
      listed = fix
    )
    testthat::test_that(
      desc = paste(text, "names what differed before the last push apart"),
      code = {
        testthat::expect_length(object = before, n = 0L)
        testthat::expect_true(object = "R/fix.R" %in% fix)
        testthat::expect_true(
          object = file.path(".setup", "logs", log) %in% fix
        )
        testthat::expect_false(object = "R/old.R" %in% fix)
        testthat::expect_true(object = "- R/old.R" %in% lines)
        testthat::expect_true(
          object = "#### Differed before the last push (not sent)" %in% lines
        )
        # not sent, and not forgotten
        testthat::expect_true(
          object = any(grepl(pattern = "^R/old\\.R ", x = unlisted))
        )
      }
    )
    testthat::test_that(
      desc = paste(text, "sends new private data only when confirmed"),
      code = {
        testthat::expect_false(object = data %in% first)
        testthat::expect_true(object = paste("-", data) %in% first_lines)
        testthat::expect_true(
          object = any(
            grepl(
              pattern = "^### New in .setup/data-private/ \\(not sent",
              x = first_lines
            )
          )
        )
        testthat::expect_true(object = known %in% first)
        testthat::expect_true(object = data %in% confirmed)
      }
    )
    unlink(x = x$root, recursive = TRUE)
  },
  text = "test-rProject-log-older-dot"
)
