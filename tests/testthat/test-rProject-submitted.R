## ---- test-rProject-submitted
lapply(
  X = 1,
  FUN = function(i,
                 text) {
    testthat::skip_on_cran()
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
    run <- function(...) {
      system2(command = "git", args = c(...), stdout = FALSE, stderr = FALSE)
    }
    # a project with a manuscript (tracked changes) and a letter (none),
    # their clean copies, the lock, and a clone of the private repository
    root <- .TestProject(name = "manTest")
    latex <- file.path(root, ".setup", "latex")
    clean <- file.path(latex, "clean")
    old <- Sys.time() - 3600
    for (stem in c("ms", "letter")) {
      dir.create(path = file.path(clean, stem), recursive = TRUE)
      source <- file.path(latex, paste0(stem, ".Rtex"))
      writeLines(text = stem, con = source)
      Sys.setFileTime(path = source, time = old)
      writeLines(
        text = c("clean", "/CreationDate (D:1)"),
        con = file.path(clean, stem, paste0(stem, ".pdf"))
      )
      writeLines(
        text = "tex",
        con = file.path(clean, stem, paste0(stem, ".tex"))
      )
      writeLines(text = "zip", con = file.path(clean, paste0(stem, ".zip")))
    }
    writeLines(
      text = c("changes", "/CreationDate (D:2)"),
      con = file.path(clean, "ms", "ms-tracked.pdf")
    )
    writeLines(
      text = c("clean", "/CreationDate (D:2)"),
      con = file.path(clean, "letter", "letter-tracked.pdf")
    )
    writeLines(
      text = c(
        "rproject_sha <- \"0123456789abcdef\"",
        "rproject_version <- \"0.0.154\"",
        "image <- \"docker.io/x/y@sha256:abc\""
      ),
      con = file.path(root, ".setup", "scripts", "rproject.lock")
    )
    origin <- file.path(dirname(path = root), "origin.git")
    run("init", "-q", "--bare", shQuote(string = origin))
    private <- file.path(root, ".verify")
    run("clone", "-q", shQuote(string = origin), shQuote(string = private))
    dir.create(path = file.path(private, ".setup", "latex"), recursive = TRUE)
    writeLines(
      text = "ms",
      con = file.path(private, ".setup", "latex", "ms.Rtex")
    )
    writeLines(
      text = "an older letter",
      con = file.path(private, ".setup", "latex", "letter.Rtex")
    )
    writeLines(
      text = ".setup/submitted/",
      con = file.path(private, ".gitignore")
    )
    run("-C", shQuote(string = private), "add", "--all")
    run("-C", shQuote(string = private), "commit", "-q", "-m", "first")
    run("-C", shQuote(string = private), "push", "-q", "-u", "origin", "HEAD")
    none <- file.path(dirname(path = root), "no-share")
    testthat::test_that(
      desc = paste(text, "refuses what is not ready"),
      code = {
        testthat::expect_error(
          object = Submitted(path = root, round = "r 1", clone = none),
          regexp = "ROUND"
        )
        testthat::expect_error(
          object = Submitted(
            path = root,
            round = "r1",
            file = "absent",
            clone = none
          ),
          regexp = "no clean copy"
        )
        # a source newer than its clean PDF; a zip older than the clean copy
        Sys.setFileTime(
          path = file.path(latex, "ms.Rtex"),
          time = Sys.time() + 3600
        )
        testthat::expect_error(
          object = Submitted(path = root, round = "r1", clone = none),
          regexp = "ms.pdf \\(older than its source\\)"
        )
        Sys.setFileTime(path = file.path(latex, "ms.Rtex"), time = old)
        Sys.setFileTime(
          path = file.path(clean, "letter.zip"),
          time = old - 3600
        )
        testthat::expect_error(
          object = Submitted(path = root, round = "r1", clone = none),
          regexp = "letter.zip \\(older than the clean copy\\)"
        )
        Sys.setFileTime(
          path = file.path(clean, "letter.zip"),
          time = Sys.time()
        )
        testthat::expect_false(
          object = dir.exists(paths = file.path(root, ".setup", "submitted"))
        )
      }
    )
    testthat::test_that(
      desc = paste(text, "archives the round with its README"),
      code = {
        said <- testthat::capture_warnings(
          code = {
            target <- suppressMessages(
              expr = Submitted(
                path = root,
                round = "r1",
                journal = "Emotion",
                id = "EMO-1",
                clone = none,
                date = "2026-12-26"
              )
            )
          }
        )
        testthat::expect_equal(
          object = basename(path = target),
          expected = "2026-12-26-r1"
        )
        # the letter's tracked PDF has the same content: left out
        testthat::expect_setequal(
          object = list.files(path = target),
          expected = c(
            "README.md", "letter.pdf", "letter.zip", "ms-tracked.pdf",
            "ms.pdf", "ms.zip"
          )
        )
        readme <- readLines(con = file.path(target, "README.md"))
        testthat::expect_equal(
          object = readme[1],
          expected = "# EMO-1: files of the round r1 (2026-12-26)"
        )
        has <- function(x) {
          any(grepl(pattern = x, x = readme, fixed = TRUE))
        }
        commit <- system2(
          command = "git",
          args = c("-C", shQuote(string = private), "rev-parse", "HEAD"),
          stdout = TRUE
        )
        testthat::expect_true(object = has(x = "Journal: Emotion."))
        testthat::expect_true(object = has(x = commit))
        testthat::expect_true(object = has(x = "docker.io/x/y@sha256:abc"))
        testthat::expect_true(object = has(x = "rProject: 0.0.154 (`0123456`"))
        testthat::expect_true(object = has(x = "No tracked PDF for letter"))
        testthat::expect_true(
          object = has(x = "none of these documents is shared")
        )
        # the letter differs from the private commit: said twice
        testthat::expect_true(
          object = has(x = "differs from that commit in `.setup/latex/letter")
        )
        testthat::expect_match(
          object = said,
          regexp = "differ from the private commit",
          all = FALSE
        )
        sums <- grep(pattern = "^[0-9a-f]{64}  ", x = readme, value = TRUE)
        testthat::expect_length(object = sums, n = 5L)
        testthat::expect_true(
          object = paste0(
            .LockSha256(file = file.path(target, "ms.pdf")),
            "  ms.pdf"
          ) %in% sums
        )
        # a round is final
        testthat::expect_error(
          object = Submitted(
            path = root,
            round = "r1",
            clone = none,
            date = "2026-12-26"
          ),
          regexp = "final"
        )
        # one document only
        one <- suppressWarnings(
          expr = suppressMessages(
            expr = Submitted(
              path = root,
              round = "r2",
              file = "ms.Rtex",
              clone = none,
              date = "2026-12-27"
            )
          )
        )
        testthat::expect_setequal(
          object = list.files(path = one),
          expected = c("README.md", "ms-tracked.pdf", "ms.pdf", "ms.zip")
        )
      }
    )
    testthat::test_that(
      desc = paste(text, "is listed and sent although .gitignore has it"),
      code = {
        changes <- .VerifyChanges(path = root, private = private)
        new <- names(x = changes)[
          changes == "missing in the private repository"
        ]
        testthat::expect_true(
          object = all(
            file.path(
              ".setup",
              "submitted",
              "2026-12-26-r1",
              c("README.md", "ms.pdf", "ms-tracked.pdf", "ms.zip")
            ) %in% new
          )
        )
        files <- file.path(
          ".setup",
          "submitted",
          "2026-12-26-r1",
          c("README.md", "ms.pdf")
        )
        logs <- file.path(root, ".setup", "logs")
        dir.create(path = logs, showWarnings = FALSE)
        writeLines(
          text = c(
            "# t", "", "## Commit message", "",
            "```", "Round r1", "", "- the files", "",
            "Log: .setup/logs/2026-12-26-round.md", "```",
            "", "## Files in this change set", "", "### New",
            paste("-", files),
            "- .setup/logs/2026-12-26-round.md"
          ),
          con = file.path(logs, "2026-12-26-round.md")
        )
        suppressMessages(expr = Send(path = root, topic = "round"))
        sent <- system2(
          command = "git",
          args = c(
            "-C", shQuote(string = private),
            "show", "--name-only", "--format="
          ),
          stdout = TRUE
        )
        testthat::expect_true(object = all(files %in% sent))
      }
    )
    testthat::test_that(
      desc = paste(text, "reads the share repository"),
      code = {
        # the manuscript is shared from the private commit; then the
        # private repository changes its source: the share is behind
        share <- file.path(dirname(path = root), "share.git")
        run("init", "-q", "--bare", shQuote(string = share))
        clone <- file.path(dirname(path = root), "share", "manTest")
        run("clone", "-q", shQuote(string = share), shQuote(string = clone))
        base <- suppressMessages(
          expr = Share(
            path = root,
            file = "ms",
            clone = clone,
            latexclean = FALSE
          )
        )
        run("-C", shQuote(string = clone), "push", "-q", "-u", "origin", "HEAD")
        rows <- .SubmittedShare(
          path = root,
          stems = c("letter", "ms"),
          clone = clone
        )
        testthat::expect_equal(object = rows$base, expected = c(NA, base))
        testthat::expect_equal(object = rows$behind, expected = c(NA, FALSE))
        testthat::expect_equal(object = rows$unported, expected = c(NA, 0L))
        writeLines(
          text = "ms, revised",
          con = file.path(private, ".setup", "latex", "ms.Rtex")
        )
        run("-C", shQuote(string = private), "commit", "-q", "-am", "later")
        said <- testthat::capture_warnings(
          code = {
            target <- suppressMessages(
              expr = Submitted(
                path = root,
                round = "r3",
                file = "ms",
                clone = clone,
                date = "2026-12-28"
              )
            )
          }
        )
        testthat::expect_match(
          object = said,
          regexp = "share repository is behind the private commit for ms",
          all = FALSE
        )
        readme <- readLines(con = file.path(target, "README.md"))
        testthat::expect_true(
          object = any(
            grepl(
              pattern = paste0(
                "  - ms: `",
                substr(x = base, start = 1L, stop = 7L),
                "` (behind"
              ),
              x = readme,
              fixed = TRUE
            )
          )
        )
        # a co-author edits the shared copy: not ported, so no round
        other <- file.path(dirname(path = root), "other")
        run("clone", "-q", shQuote(string = share), shQuote(string = other))
        writeLines(text = "edit", con = file.path(other, "ms", "ms.tex"))
        run("-C", shQuote(string = other), "commit", "-q", "-am", "edit")
        run("-C", shQuote(string = other), "push", "-q")
        run("-C", shQuote(string = clone), "fetch", "-q")
        testthat::expect_error(
          object = Submitted(
            path = root,
            round = "r4",
            file = "ms",
            clone = clone
          ),
          regexp = "not ported in ms"
        )
      }
    )
    unlink(x = dirname(path = root), recursive = TRUE)
  },
  text = "test-rProject-submitted"
)
