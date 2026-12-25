## ---- test-rProject-public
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
    root <- tempfile(pattern = "public")
    dir.create(path = root)
    system2(
      command = "git",
      args = c("-C", shQuote(string = root), "init", "-q"),
      stdout = FALSE,
      stderr = FALSE
    )
    write(
      root = root,
      file = ".gitignore",
      text = c(".setup/ai/", "*secrets*")
    )
    write(root = root, file = "R/foo.R", text = "Foo <- function() 1")
    write(root = root, file = ".setup/ai/plan.md", text = "private plan")
    token <- paste0("ghp_", strrep(x = "a", times = 36))
    # a token in an ignored file is never published
    write(
      root = root,
      file = ".setup/scripts/secrets.R",
      text = paste0("x <- \"", token, "\"")
    )
    testthat::test_that(
      desc = paste(text, "passes a safe export"),
      code = {
        testthat::skip_on_os(os = "windows")
        exported <- suppressMessages(expr = Public(path = root))
        testthat::expect_true(object = "R/foo.R" %in% exported)
        testthat::expect_false(object = ".setup/ai/plan.md" %in% exported)
      }
    )
    testthat::test_that(
      desc = paste(text, "stops on a private file in the export"),
      code = {
        write(root = root, file = ".gitignore", text = "*secrets*")
        testthat::expect_error(
          object = suppressMessages(expr = Public(path = root)),
          regexp = ".setup/ai/plan.md (private)",
          fixed = TRUE
        )
      }
    )
    testthat::test_that(
      desc = paste(text, "stops on a token in a published file"),
      code = {
        write(
          root = root,
          file = ".gitignore",
          text = c(".setup/ai/", "*secrets*")
        )
        write(
          root = root,
          file = "R/token.R",
          text = paste0("x <- \"", token, "\"")
        )
        testthat::expect_error(
          object = suppressMessages(expr = Public(path = root)),
          regexp = "R/token.R:1 (github)",
          fixed = TRUE
        )
      }
    )
    unlink(x = file.path(root, "R", "token.R"))
    system2(
      command = "git",
      args = c(
        "-C",
        shQuote(string = root),
        "remote",
        "add",
        "origin",
        "git@github-owner:owner/private-repo.git"
      ),
      stdout = FALSE,
      stderr = FALSE
    )
    testthat::test_that(
      desc = paste(
        text,
        "stops when public-github.md is missing and origin is set"
      ),
      code = {
        testthat::skip_on_os(os = "windows")
        testthat::expect_error(
          object = suppressMessages(expr = Public(path = root)),
          regexp = "public-github.md is missing"
        )
      }
    )
    testthat::test_that(
      desc = paste(text, "stops when origin is not the public repository"),
      code = {
        testthat::skip_on_os(os = "windows")
        write(
          root = root,
          file = ".setup/repo/public-github.md",
          text = "owner/public-repo"
        )
        testthat::expect_error(
          object = suppressMessages(expr = Public(path = root)),
          regexp = "origin is owner/private-repo, but the public repository"
        )
      }
    )
    testthat::test_that(
      desc = paste(text, "stops when the project has no public repository"),
      code = {
        testthat::skip_on_os(os = "windows")
        write(root = root, file = ".setup/repo/public-github.md", text = "none")
        testthat::expect_error(
          object = suppressMessages(expr = Public(path = root)),
          regexp = "no public repository"
        )
      }
    )
    testthat::test_that(
      desc = paste(
        text,
        "passes when origin is the public repository, in any form"
      ),
      code = {
        testthat::skip_on_os(os = "windows")
        write(
          root = root,
          file = ".setup/repo/public-github.md",
          text = "owner/private-repo"
        )
        write(
          root = root,
          file = ".gitignore",
          text = c(".setup/ai/", ".setup/repo/", "*secrets*")
        )
        testthat::expect_no_error(
          object = suppressMessages(expr = Public(path = root))
        )
        testthat::expect_identical(
          object = .GitRemoteRepo(
            remote = c(
              "https://github.com/owner/repo.git",
              "https://github.com/owner/repo/",
              "git@github.com:owner/repo.git",
              "git@github-owner:owner/repo"
            )
          ),
          expected = rep(x = "owner/repo", times = 4L)
        )
      }
    )
    unlink(x = root, recursive = TRUE)
    # a folder that is not a git repository (e.g., downloaded from Overleaf)
    root <- tempfile(pattern = "public-nogit")
    write(root = root, file = ".gitignore", text = ".setup/ai/")
    write(root = root, file = "R/foo.R", text = "Foo <- function() 1")
    write(root = root, file = ".setup/ai/plan.md", text = "private plan")
    write(root = root, file = ".setup/repo/.gitignore", text = c("*", "*/"))
    write(
      root = root,
      file = ".setup/repo/private-github.md",
      text = "owner/repo"
    )
    testthat::test_that(
      desc = paste(text, "applies .gitignore outside a git repository"),
      code = {
        testthat::skip_on_os(os = "windows")
        exported <- suppressMessages(expr = Public(path = root))
        testthat::expect_true(object = "R/foo.R" %in% exported)
        testthat::expect_false(object = ".setup/ai/plan.md" %in% exported)
        testthat::expect_false(
          object = ".setup/repo/private-github.md" %in% exported
        )
        testthat::expect_false(
          object = dir.exists(paths = file.path(root, ".git"))
        )
      }
    )
    testthat::test_that(
      desc = paste(text, "stops on .setup/todo in the export"),
      code = {
        testthat::skip_on_os(os = "windows")
        write(root = root, file = ".setup/todo/todo.txt", text = "1. an item")
        testthat::expect_error(
          object = suppressMessages(expr = Public(path = root)),
          regexp = ".setup/todo/todo.txt (private)",
          fixed = TRUE
        )
        unlink(x = file.path(root, ".setup", "todo"), recursive = TRUE)
      }
    )
    testthat::test_that(
      desc = paste(text, "stops on .setup/repo in the export"),
      code = {
        testthat::skip_on_os(os = "windows")
        unlink(x = file.path(root, ".setup", "repo", ".gitignore"))
        testthat::expect_error(
          object = suppressMessages(expr = Public(path = root)),
          regexp = ".setup/repo/private-github.md (private)",
          fixed = TRUE
        )
      }
    )
    testthat::test_that(
      desc = paste(text, "stops when the push would delete a workflow"),
      code = {
        testthat::skip_on_os(os = "windows")
        fresh <- tempfile(pattern = "public")
        dir.create(path = fresh)
        git <- function(args) {
          system2(
            command = "git",
            args = c(
              "-C", shQuote(string = fresh),
              "-c", "user.name=test", "-c", "user.email=test@example.com",
              args
            ),
            stdout = FALSE,
            stderr = FALSE
          )
        }
        git(args = c("init", "-q"))
        write(root = fresh, file = "R/foo.R", text = "Foo <- function() 1")
        write(
          root = fresh,
          file = ".github/workflows/make.yml",
          text = "on: push"
        )
        git(args = c("add", "--all"))
        git(args = c("commit", "-q", "-m", "first"))
        testthat::expect_true(
          object = "R/foo.R" %in% suppressMessages(expr = Public(path = fresh))
        )
        unlink(x = file.path(fresh, ".github"), recursive = TRUE)
        testthat::expect_error(
          object = suppressMessages(expr = Public(path = fresh)),
          regexp = ".github/workflows/make.yml (the push would delete",
          fixed = TRUE
        )
        unlink(x = fresh, recursive = TRUE)
      }
    )
    unlink(x = root, recursive = TRUE)
    testthat::test_that(
      desc = paste(text, "untracks a tracked file that is ignored"),
      code = {
        testthat::skip_on_os(os = "windows")
        fresh <- tempfile(pattern = "public")
        dir.create(path = fresh)
        git <- function(args, stdout = FALSE) {
          system2(
            command = "git",
            args = c(
              "-C", shQuote(string = fresh),
              "-c", "user.name=test", "-c", "user.email=test@example.com",
              args
            ),
            stdout = stdout,
            stderr = FALSE
          )
        }
        git(args = c("init", "-q"))
        write(root = fresh, file = "R/foo.R", text = "Foo <- function() 1")
        write(root = fresh, file = "scripts/a b.R", text = "x <- 1")
        write(root = fresh, file = ".setup/ai/plan.md", text = "a plan")
        git(args = c("add", "--all"))
        git(args = c("commit", "-q", "-m", "first"))
        # the project now holds them back; git keeps tracking them
        write(
          root = fresh,
          file = ".gitignore",
          text = c("scripts/", ".setup/ai/")
        )
        messages <- testthat::capture_messages(
          code = exported <- Public(path = fresh)
        )
        testthat::expect_match(
          object = paste(messages, collapse = ""),
          regexp = "Removed from the public repository"
        )
        testthat::expect_match(
          object = paste(messages, collapse = ""),
          regexp = "- scripts/a b.R",
          fixed = TRUE
        )
        testthat::expect_identical(
          object = .PublicUntrack(path = fresh),
          expected = list(
            removed = character(length = 0L),
            left = character(length = 0L)
          )
        )
        testthat::expect_true(
          object = file.exists(file.path(fresh, "scripts", "a b.R"))
        )
        # the commit make auto makes holds what Public() returned
        git(args = c("add", "--all"))
        git(args = c("commit", "-q", "-m", "second"))
        tree <- git(
          args = c(
            "-c", "core.quotePath=false",
            "ls-tree", "-r", "--name-only", "HEAD"
          ),
          stdout = TRUE
        )
        testthat::expect_setequal(object = tree, expected = exported)
        testthat::expect_false(object = "scripts/a b.R" %in% tree)
        testthat::expect_false(object = ".setup/ai/plan.md" %in% tree)
        unlink(x = fresh, recursive = TRUE)
      }
    )
    testthat::test_that(
      desc = paste(text, "leaves the index alone without .git"),
      code = {
        testthat::skip_on_os(os = "windows")
        plain <- tempfile(pattern = "public")
        dir.create(path = plain)
        write(root = plain, file = "R/foo.R", text = "Foo <- function() 1")
        testthat::expect_identical(
          object = .PublicUntrack(path = plain),
          expected = list(
            removed = character(length = 0L),
            left = character(length = 0L)
          )
        )
        unlink(x = plain, recursive = TRUE)
      }
    )
    testthat::test_that(
      desc = paste(text, "stops when a public script names a held-back one"),
      code = {
        testthat::skip_on_os(os = "windows")
        scripts <- tempfile(pattern = "public-scripts")
        dir.create(path = scripts)
        system2(
          command = "git",
          args = c("-C", shQuote(string = scripts), "init", "-q"),
          stdout = FALSE,
          stderr = FALSE
        )
        folder <- ".setup/data-analysis"
        main <- file.path(folder, "data-analysis-000.R")
        helper <- file.path(folder, "data-analysis-io.R")
        write(
          root = scripts,
          file = main,
          text = "source(file = file.path(\"x\", \"data-analysis-io.R\"))"
        )
        write(root = scripts, file = helper, text = "Io <- function() 1")
        # both public
        write(root = scripts, file = ".gitignore", text = "*secrets*")
        testthat::expect_true(
          object = helper %in% suppressMessages(
            expr = Public(path = scripts)
          )
        )
        # the helper held back
        write(
          root = scripts,
          file = ".gitignore",
          text = c("*secrets*", "data-analysis-io.R")
        )
        testthat::expect_error(
          object = suppressMessages(expr = Public(path = scripts)),
          regexp = paste(main, "names", helper),
          fixed = TRUE
        )
        # a name in a comment does not count
        write(
          root = scripts,
          file = main,
          text = c(
            "# see data-analysis-io.R",
            "x <- \"my-data-analysis-io.R\""
          )
        )
        testthat::expect_false(
          object = helper %in% suppressMessages(
            expr = Public(path = scripts)
          )
        )
        # both held back
        write(
          root = scripts,
          file = ".gitignore",
          text = c("*secrets*", ".setup/data-analysis/")
        )
        testthat::expect_false(
          object = main %in% suppressMessages(
            expr = Public(path = scripts)
          )
        )
        unlink(x = scripts, recursive = TRUE)
      }
    )
  },
  text = "test-rProject-public"
)
