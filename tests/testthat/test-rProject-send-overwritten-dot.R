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
    hash <- function(file) {
      git("hash-object", "--no-filters", "--", shQuote(string = file))
    }
    git("init", "-q")
    send <- "A send\n\nLog: .setup/logs/2026-01-01-topic.md"
    commit(file = "R/a.R", text = "sent", message = send)
    commit(file = "R/a.R", text = "user 1", message = "Old push")
    commit(file = "R/a.R", text = "sent 2", message = send)
    commit(file = "R/a.R", text = "user 2", message = "Later push")
    # the session's base: every push of the user's is older than it
    base <- commit(file = "R/b.R", text = "b", message = send)
    here <- file.path(path, "R", "a.R")
    # a stale copy: the version of the first send
    writeLines(text = "sent", con = here)
    stale <- .SendOverwritten(
      path = path,
      private = private,
      files = "R/a.R",
      base = base
    )
    stale_base <- .SendOverwrittenBase(
      private = private,
      file = "R/a.R",
      mine = hash(file = here)
    )
    # no base at all: the stale copy is still found
    no_base <- .SendOverwritten(
      path = path,
      private = private,
      files = "R/a.R"
    )
    # a copy that is in no version: its base is not known, nothing is added
    writeLines(text = "mine", con = here)
    changed <- .SendOverwritten(
      path = path,
      private = private,
      files = "R/a.R",
      base = base
    )
    changed_base <- .SendOverwrittenBase(
      private = private,
      file = "R/a.R",
      mine = hash(file = here)
    )
    # the pushed version: nothing
    writeLines(text = "user 2", con = here)
    pushed <- .SendOverwritten(
      path = path,
      private = private,
      files = "R/a.R",
      base = base
    )
    # a commit that the session's base and the stale copy both find is
    # named once
    writeLines(text = "sent 2", con = here)
    first <- git("rev-list", "--max-parents=0", "HEAD")
    both <- .SendOverwritten(
      path = path,
      private = private,
      files = "R/a.R",
      base = first
    )
    testthat::test_that(
      desc = paste(text, "a stale copy and a push older than the base"),
      code = {
        testthat::expect_length(object = stale, n = 1L)
        testthat::expect_match(
          object = stale,
          regexp = paste0(
            "^overwrites: R/a\\.R \\([0-9a-f]+ Later push; ",
            "[0-9a-f]+ Old push\\)$"
          )
        )
        testthat::expect_length(object = stale_base, n = 2L)
        testthat::expect_match(object = stale_base[1], regexp = "Later push$")
        testthat::expect_match(object = stale_base[2], regexp = "Old push$")
        testthat::expect_identical(object = no_base, expected = stale)
        testthat::expect_length(object = changed, n = 0L)
        testthat::expect_length(object = changed_base, n = 0L)
        testthat::expect_length(object = pushed, n = 0L)
        testthat::expect_length(object = both, n = 1L)
        testthat::expect_match(
          object = both,
          regexp = "^overwrites: R/a\\.R \\(\\S+ Later push; \\S+ Old push\\)$"
        )
        testthat::expect_length(
          object = .SendOverwrittenBase(
            private = private,
            file = "R/a.R",
            mine = character(length = 0L)
          ),
          n = 0L
        )
      }
    )
    unlink(x = root, recursive = TRUE)
  },
  text = "test-rProject-send-overwritten-dot"
)
