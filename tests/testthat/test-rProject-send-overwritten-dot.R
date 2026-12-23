## ---- test-rProject-send-overwritten-dot
lapply(
  X = 1,
  FUN = function(i,
                 text) {
    testthat::skip_if(condition = !nzchar(x = Sys.which(names = "git")))
    root <- tempfile(pattern = "overwritten")
    path <- file.path(root, "proj")
    private <- file.path(path, ".verify")
    dir.create(path = file.path(path, "R"), recursive = TRUE)
    dir.create(path = file.path(private, "R"), recursive = TRUE)
    git <- function(...) {
      system2(
        command = "git",
        args = c(
          "-C", shQuote(string = private),
          "-c", "user.name=t", "-c", "user.email=t@t",
          # Windows: keep the line ends as written, as hash-object reads them
          "-c", "core.autocrlf=false", ...
        ),
        stdout = TRUE,
        stderr = FALSE
      )
    }
    commit <- function(file, text, message) {
      writeLines(text = text, con = file.path(private, file))
      git("add", "--all")
      git("commit", "-q", "-m", shQuote(string = message))
      git("rev-parse", "HEAD")
    }
    git("init", "-q")
    commit(file = "R/b.R", text = "b", message = "first")
    base <- commit(file = "R/a.R", text = "a", message = "second")
    # the user's push, then a send (its message names a log)
    commit(file = "R/a.R", text = "user", message = "Update on Overleaf")
    commit(
      file = "R/b.R",
      text = "sent",
      message = "A send\n\nLog: .setup/logs/2026-01-01-topic.md"
    )
    files <- c("R/a.R", "R/b.R", "R/new.R")
    writeLines(text = "mine", con = file.path(path, "R", "a.R"))
    writeLines(text = "mine", con = file.path(path, "R", "b.R"))
    writeLines(text = "new", con = file.path(path, "R", "new.R"))
    differs <- .SendOverwritten(
      path = path,
      private = private,
      files = files,
      base = base
    )
    writeLines(text = "user", con = file.path(path, "R", "a.R"))
    same <- .SendOverwritten(
      path = path,
      private = private,
      files = files,
      base = base
    )
    writeLines(text = "mine", con = file.path(path, "R", "a.R"))
    unknown <- .SendOverwritten(
      path = path,
      private = private,
      files = files,
      base = strrep(x = "0", times = 40)
    )
    no_file <- .SendOverwritten(
      path = path,
      private = private,
      files = files
    )
    # the base that verify.sh keeps: <work>/tmp/verify/<project>.base
    dir.create(path = file.path(root, "tmp", "verify"), recursive = TRUE)
    writeLines(
      text = base,
      con = file.path(root, "tmp", "verify", "proj.base")
    )
    from_file <- .SendOverwritten(
      path = path,
      private = private,
      files = files
    )
    testthat::test_that(
      desc = text,
      code = {
        testthat::expect_length(object = differs, n = 1L)
        testthat::expect_match(
          object = differs,
          regexp = "^overwrites: R/a\\.R \\([0-9a-f]+ Update on Overleaf\\)$"
        )
        testthat::expect_length(object = same, n = 0L)
        testthat::expect_length(object = unknown, n = 0L)
        testthat::expect_length(object = no_file, n = 0L)
        testthat::expect_identical(object = from_file, expected = differs)
      }
    )
    unlink(x = root, recursive = TRUE)
  },
  text = "test-rProject-send-overwritten-dot"
)
