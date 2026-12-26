## ---- test-rProject-share-renamed-dot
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
    root <- tempfile(pattern = "renamed")
    path <- file.path(root, "proj")
    latex <- file.path(path, ".setup", "latex")
    origin <- file.path(root, "origin.git")
    clone <- file.path(root, "share", "proj")
    run <- function(...) {
      system2(command = "git", args = c(...), stdout = FALSE, stderr = FALSE)
    }
    document <- function(stem) {
      clean <- file.path(latex, "clean", stem)
      dir.create(path = clean, recursive = TRUE)
      writeLines(text = stem, con = file.path(clean, paste0(stem, ".tex")))
      writeLines(text = "pdf", con = file.path(clean, paste0(stem, ".pdf")))
      writeLines(text = stem, con = file.path(latex, paste0(stem, ".Rtex")))
    }
    share <- function(stem) {
      suppressMessages(
        expr = Share(
          path = path,
          file = stem,
          clone = clone,
          latexclean = FALSE
        )
      )
      run("-C", shQuote(string = clone), "push", "-q", "-u", "origin", "HEAD")
    }
    for (stem in c("ms-v2", "letter-v2", "other")) {
      document(stem = stem)
    }
    run("init", "-q", "--bare", shQuote(string = origin))
    run("clone", "-q", shQuote(string = origin), shQuote(string = clone))
    for (stem in c("ms-v2", "letter-v2", "other")) {
      share(stem = stem)
    }
    # a co-author edits the letter; then both documents are renamed
    writeLines(text = "edit", con = file.path(clone, "letter-v2", "new.tex"))
    run("-C", shQuote(string = clone), "add", "--all")
    run("-C", shQuote(string = clone), "commit", "-q", "-m", "edit")
    run("-C", shQuote(string = clone), "push", "-q")
    unlink(x = file.path(latex, c("ms-v2.Rtex", "letter-v2.Rtex")))
    document(stem = "ms")
    share(stem = "ms")
    state <- utils::read.delim(
      file = file.path(path, ".setup", "repo", "share-state.tsv")
    )
    testthat::test_that(
      desc = paste(text, "removes the old folder, not an edited one"),
      code = {
        testthat::expect_equal(
          object = sort(x = list.files(path = clone)),
          expected = c("letter-v2", "ms", "other")
        )
        testthat::expect_equal(
          object = sort(x = state$stem),
          expected = c("letter-v2", "ms", "other")
        )
        testthat::expect_length(
          object = .VerifyGit(
            private = clone,
            args = c("status", "--porcelain")
          ),
          n = 0L
        )
      }
    )
    unlink(x = root, recursive = TRUE)
  },
  text = "test-rProject-share-renamed-dot"
)
