## ---- test-rProject-run-output-dot
lapply(
  X = 1,
  FUN = function(i,
                 text) {
    testthat::skip_if(condition = !nzchar(x = Sys.which(names = "git")))
    kept <- ".sim/output/kept.txt"
    gone <- ".sim/logs/gone.txt"
    x <- .TestClone(
      files = stats::setNames(
        object = c("a", "sim", "kept", "gone"),
        nm = c("R/a.R", ".sim/run.sh", kept, gone)
      )
    )
    # the commit that index.md records has every file: what is missing here
    # was deleted here
    sha <- x$git("rev-parse", "--short", "HEAD")
    index <- file.path(x$path, ".setup", "logs", "index.md")
    cat(
      paste0("| 2026-01-01 | ", sha, " | a.md | first | ok |\n"),
      file = index,
      append = TRUE
    )
    output <- c(".sim/output/p1/r1.txt", ".sim/logs/p1/r1.err")
    for (file in output) {
      x$write(file = file)
    }
    # a copy that a stopped send left in the clone, hidden by a .gitignore
    left <- ".sim/output/p1/left.txt"
    x$write(file = left, text = "here")
    x$write(file = left, text = "there", dir = x$private)
    x$write(file = ".sim/run.sh", text = "changed")
    x$write(file = ".sim/results/fit.txt")
    x$write(file = kept, text = "changed")
    unlink(x = file.path(x$path, gone))
    status <- .VerifyChanges(path = x$path, private = x$private)
    log <- suppressMessages(expr = Log(path = x$path, topic = "topic"))
    fixup <- suppressMessages(
      expr = FixUp(path = x$path, topic = "topic", summary = "Fix")
    )
    lines <- readLines(con = fixup)
    listed <- .VerifyLogFiles(log_file = log, project = "proj")
    testthat::test_that(
      desc = paste(text, "leaves out run output that is not committed"),
      code = {
        testthat::expect_equal(
          object = .RunOutput(
            files = c(output, left, kept, ".sim/run.sh", ".sim/output"),
            private = x$private
          ),
          expected = c(TRUE, TRUE, TRUE, FALSE, FALSE, TRUE)
        )
        testthat::expect_true(
          object = .RunOutput(files = kept, private = x$root)
        )
        testthat::expect_false(
          object = any(c(output, left) %in% names(x = status))
        )
        for (file in c(output, left)) {
          testthat::expect_false(
            object = any(grepl(pattern = file, x = lines, fixed = TRUE))
          )
        }
      }
    )
    testthat::test_that(
      desc = paste(text, "still lists the scripts and the results"),
      code = {
        sent <- listed$file[listed$action == "send"]
        testthat::expect_true(
          object = all(c(".sim/run.sh", ".sim/results/fit.txt") %in% sent)
        )
        # once in the change set, once in the fix-up
        testthat::expect_equal(
          object = sum(lines == "- .sim/run.sh"),
          expected = 2L
        )
      }
    )
    testthat::test_that(
      desc = paste(text, "compares a committed file and never deletes it"),
      code = {
        testthat::expect_equal(object = status[[kept]], expected = "different")
        testthat::expect_true(
          object = kept %in% listed$file[listed$action == "send"]
        )
        testthat::expect_equal(
          object = status[[gone]],
          expected = "missing locally"
        )
        testthat::expect_true(object = paste("-", gone) %in% lines)
        testthat::expect_false(object = gone %in% listed$file)
      }
    )
    unlink(x = x$root, recursive = TRUE)
  },
  text = "test-rProject-run-output-dot"
)
