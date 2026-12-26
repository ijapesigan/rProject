## ---- test-rProject-share-pull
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
        GIT_COMMITTER_EMAIL = "t@t",
        RPROJECT_SHARE_WORD = "FALSE"
      )
    )
    root <- tempfile(pattern = "share-pull")
    path <- file.path(root, "proj")
    clean <- file.path(path, ".setup", "latex", "clean", "ms")
    dir.create(path = clean, recursive = TRUE)
    writeLines(text = "one", con = file.path(clean, "ms.tex"))
    writeLines(text = "pdf", con = file.path(clean, "ms.pdf"))
    run <- function(...) {
      system2(command = "git", args = c(...), stdout = FALSE, stderr = FALSE)
    }
    origin <- file.path(root, "origin.git")
    clone <- file.path(root, "share", "proj")
    run("init", "-q", "--bare", shQuote(string = origin))
    run("clone", "-q", shQuote(string = origin), shQuote(string = clone))
    testthat::test_that(
      desc = paste(text, "stops when the manuscript was never shared"),
      code = {
        testthat::expect_error(
          object = SharePull(path = path, file = "ms", clone = clone),
          regexp = "never shared"
        )
      }
    )
    shared <- suppressMessages(
      expr = Share(path = path, file = "ms", clone = clone, latexclean = FALSE)
    )
    run("-C", shQuote(string = clone), "push", "-q", "-u", "origin", "HEAD")
    testthat::test_that(
      desc = paste(text, "no edits: no commits and an empty diff"),
      code = {
        incoming <- suppressMessages(
          expr = SharePull(path = path, file = "ms.Rtex", clone = clone)
        )
        testthat::expect_equal(
          object = basename(path = incoming),
          expected = "ms-incoming"
        )
        testthat::expect_length(
          object = readLines(con = file.path(incoming, "commits.txt")),
          n = 0L
        )
        testthat::expect_length(
          object = readLines(con = file.path(incoming, "incoming.diff")),
          n = 0L
        )
      }
    )
    # a co-author edits the text and adds a file
    writeLines(text = "two", con = file.path(clone, "ms", "ms.tex"))
    writeLines(text = "new", con = file.path(clone, "ms", "extra.tex"))
    run("-C", shQuote(string = clone), "add", "--all")
    run("-C", shQuote(string = clone), "commit", "-q", "-m", "edit")
    run("-C", shQuote(string = clone), "push", "-q")
    testthat::test_that(
      desc = paste(text, "the edits, then done = TRUE moves the base"),
      code = {
        incoming <- suppressMessages(
          expr = SharePull(path = path, file = "ms", clone = clone)
        )
        diff <- readLines(con = file.path(incoming, "incoming.diff"))
        testthat::expect_true(object = all(c("-one", "+two") %in% diff))
        testthat::expect_true(
          object = file.exists(file.path(incoming, "new", "extra.tex"))
        )
        # reading the edits does not record them as ported
        testthat::expect_equal(
          object = .ShareState(path = path, stem = "ms"),
          expected = shared
        )
        base <- suppressMessages(
          expr = SharePull(
            path = path,
            file = "ms",
            clone = clone,
            done = TRUE
          )
        )
        testthat::expect_false(object = identical(x = base, y = shared))
        testthat::expect_equal(
          object = .ShareState(path = path, stem = "ms"),
          expected = base
        )
      }
    )
    unlink(x = root, recursive = TRUE)
  },
  text = "test-rProject-share-pull"
)
