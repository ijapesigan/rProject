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
        GIT_COMMITTER_EMAIL = "t@t",
        RPROJECT_SHARE_WORD = "FALSE"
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
          expected = c(
            "ms/bib.bib", "ms/figures/f.pdf", "ms/ms.tex", "ms/pdf/ms.pdf"
          )
        )
        # without the Word copy (noword), the PDF is still shared; it is
        # not an edit to port
        testthat::expect_false(
          object = dir.exists(paths = file.path(incoming, "new", "pdf"))
        )
        testthat::expect_false(
          object = any(grepl(pattern = "ms/pdf/", x = diff, fixed = TRUE))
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

## ---- test-rProject-share-word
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
        RPROJECT_SHARE_WORD = NA
      )
    )
    root <- tempfile(pattern = "share")
    path <- file.path(root, "proj")
    clean <- file.path(path, ".setup", "latex", "clean")
    dir.create(path = file.path(clean, "ms"), recursive = TRUE)
    writeLines(text = "one", con = file.path(clean, "ms", "ms.tex"))
    writeLines(text = "pdf", con = file.path(clean, "ms", "ms.pdf"))
    writeLines(
      text = "tracked",
      con = file.path(clean, "ms", "ms-tracked.pdf")
    )
    # LatexWord() needs pandoc and LaTeX: its output, as it writes it
    testthat::local_mocked_bindings(
      LatexWord = function(path,
                           file,
                           latexclean) {
        out <- file.path(path, ".setup", "latex", "clean", "ms-word")
        dir.create(
          path = file.path(out, "versions"),
          showWarnings = FALSE,
          recursive = TRUE
        )
        writeLines(text = "docx", con = file.path(out, "ms.docx"))
        writeLines(text = "pdf", con = file.path(out, "ms.pdf"))
        writeLines(text = "report", con = file.path(out, "report.txt"))
        invisible(x = file.path(out, "ms.docx"))
      }
    )
    run <- function(...) {
      system2(command = "git", args = c(...), stdout = FALSE, stderr = FALSE)
    }
    files <- function(dir) {
      sort(
        x = system2(
          command = "git",
          args = c("-C", shQuote(string = dir), "ls-files"),
          stdout = TRUE
        )
      )
    }
    origin <- file.path(root, "origin.git")
    run("init", "-q", "--bare", shQuote(string = origin))
    clone <- file.path(root, "share", "proj")
    run("clone", "-q", shQuote(string = origin), shQuote(string = clone))
    push <- function() {
      run("-C", shQuote(string = clone), "push", "-q", "-u", "origin", "HEAD")
    }
    suppressMessages(
      expr = Share(path = path, file = "ms", clone = clone, latexclean = FALSE)
    )
    push()
    shared <- files(dir = clone)
    # a co-author replaces the Word copy in Overleaf: not an edit to port
    other <- file.path(root, "other")
    run("clone", "-q", shQuote(string = origin), shQuote(string = other))
    writeLines(text = "edited", con = file.path(other, "ms", "word", "ms.docx"))
    run("-C", shQuote(string = other), "commit", "-q", "-am", "word")
    run("-C", shQuote(string = other), "push", "-q")
    run("-C", shQuote(string = clone), "fetch", "-q")
    run("-C", shQuote(string = clone), "reset", "-q", "--hard", "@{upstream}")
    incoming <- suppressMessages(
      expr = SharePull(path = path, file = "ms", clone = clone)
    )
    writeLines(text = "two", con = file.path(clean, "ms", "ms.tex"))
    again <- suppressMessages(
      expr = Share(path = path, file = "ms", clone = clone, latexclean = FALSE)
    )
    push()
    docx <- readLines(con = file.path(clone, "ms", "word", "ms.docx"))
    withr::local_envvar(.new = c(RPROJECT_SHARE_WORD = "FALSE"))
    writeLines(text = "three", con = file.path(clean, "ms", "ms.tex"))
    suppressMessages(
      expr = Share(path = path, file = "ms", clone = clone, latexclean = FALSE)
    )
    testthat::test_that(
      desc = text,
      code = {
        testthat::expect_equal(
          object = shared,
          expected = c(
            "ms/ms.tex", "ms/pdf/ms-tracked.pdf", "ms/pdf/ms.pdf",
            "ms/word/ms.docx"
          )
        )
        testthat::expect_length(
          object = readLines(con = file.path(incoming, "commits.txt")),
          n = 0L
        )
        testthat::expect_false(
          object = dir.exists(paths = file.path(incoming, "new", "word"))
        )
        testthat::expect_equal(object = nchar(x = again), expected = 40L)
        # made fresh at the share, over the co-author's file
        testthat::expect_equal(object = docx, expected = "docx")
        # noword: no word/, and the PDFs stay
        testthat::expect_equal(
          object = files(dir = clone),
          expected = c("ms/ms.tex", "ms/pdf/ms-tracked.pdf", "ms/pdf/ms.pdf")
        )
        testthat::expect_false(
          object = dir.exists(paths = file.path(incoming, "new", "pdf"))
        )
      }
    )
    unlink(x = root, recursive = TRUE)
  },
  text = "test-rProject-share-word"
)
