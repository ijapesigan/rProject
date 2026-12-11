## ---- test-rProject-share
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
    root <- tempfile(pattern = "share")
    path <- file.path(root, "proj")
    clean <- file.path(path, ".setup", "latex", "clean", "ms")
    dir.create(path = file.path(clean, "figures"), recursive = TRUE)
    writeLines(text = "one", con = file.path(clean, "ms.tex"))
    writeLines(text = "fig", con = file.path(clean, "figures", "f.pdf"))
    writeLines(text = "bib", con = file.path(clean, "bib.bib"))
    writeLines(text = "pdf", con = file.path(clean, "ms.pdf"))
    writeLines(text = "bbl", con = file.path(clean, "ms.bbl"))
    run <- function(...) {
      system2(command = "git", args = c(...), stdout = FALSE, stderr = FALSE)
    }
    origin <- file.path(root, "origin.git")
    run("init", "-q", "--bare", shQuote(string = origin))
    clone <- file.path(root, "share", "proj")
    run("clone", "-q", shQuote(string = origin), shQuote(string = clone))
    # figures are shared although git is told to ignore PDFs
    writeLines(
      text = "*.pdf",
      con = file.path(clone, ".git", "info", "exclude")
    )
    push <- function() {
      run("-C", shQuote(string = clone), "push", "-q", "-u", "origin", "HEAD")
    }
    first <- suppressMessages(
      expr = Share(path = path, file = "ms", clone = clone, latexclean = FALSE)
    )
    push()
    shared <- sort(
      x = system2(
        command = "git",
        args = c("-C", shQuote(string = clone), "ls-files"),
        stdout = TRUE
      )
    )
    # a co-author edits in Overleaf (a commit in another clone)
    other <- file.path(root, "other")
    run("clone", "-q", shQuote(string = origin), shQuote(string = other))
    writeLines(text = "two", con = file.path(other, "ms", "ms.tex"))
    run("-C", shQuote(string = other), "commit", "-q", "-am", "edit")
    run("-C", shQuote(string = other), "push", "-q")
    run("-C", shQuote(string = clone), "fetch", "-q")
    run("-C", shQuote(string = clone), "reset", "-q", "--hard", "@{upstream}")
    refused <- tryCatch(
      expr = suppressMessages(
        expr = Share(
          path = path,
          file = "ms",
          clone = clone,
          latexclean = FALSE
        )
      ),
      error = function(e) {
        "refused"
      }
    )
    incoming <- suppressMessages(
      expr = SharePull(path = path, file = "ms", clone = clone)
    )
    diff <- readLines(con = file.path(incoming, "incoming.diff"))
    commits <- readLines(con = file.path(incoming, "commits.txt"))
    head <- suppressMessages(
      expr = SharePull(path = path, file = "ms", clone = clone, done = TRUE)
    )
    writeLines(text = "three", con = file.path(clean, "ms.tex"))
    second <- suppressMessages(
      expr = Share(path = path, file = "ms", clone = clone, latexclean = FALSE)
    )
    testthat::test_that(
      desc = text,
      code = {
        testthat::expect_equal(
          object = shared,
          expected = c("ms/bib.bib", "ms/figures/f.pdf", "ms/ms.tex")
        )
        testthat::expect_equal(
          object = .ShareState(path = path, stem = "ms"),
          expected = second
        )
        testthat::expect_false(object = identical(x = first, y = second))
        testthat::expect_equal(object = refused, expected = "refused")
        testthat::expect_true(object = "+two" %in% diff)
        testthat::expect_length(object = commits, n = 1L)
        testthat::expect_true(object = grepl(pattern = "edit$", x = commits))
        testthat::expect_equal(
          object = readLines(con = file.path(incoming, "new", "ms.tex")),
          expected = "two"
        )
        testthat::expect_equal(
          object = nchar(x = head),
          expected = 40L
        )
        testthat::expect_equal(
          object = readLines(con = file.path(clone, "ms", "ms.tex")),
          expected = "three"
        )
        testthat::expect_equal(
          object = .ShareStem(file = "dir/ms.Rtex"),
          expected = "ms"
        )
      }
    )
    unlink(x = root, recursive = TRUE)
  },
  text = "test-rProject-share"
)
