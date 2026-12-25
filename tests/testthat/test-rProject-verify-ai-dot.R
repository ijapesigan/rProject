## ---- test-rProject-verify-ai-dot
lapply(
  X = 1,
  FUN = function(i,
                 text) {
    write <- function(root, file, text) {
      dir.create(
        path = dirname(path = file.path(root, file)),
        showWarnings = FALSE,
        recursive = TRUE
      )
      writeLines(text = text, con = file.path(root, file))
    }
    root <- tempfile(pattern = "verifyai")
    path <- file.path(root, "project")
    private <- file.path(root, "private")
    copilot <- ".github/copilot-instructions.md"
    for (file in c("AGENTS.md", "CLAUDE.md", copilot, "NAMESPACE")) {
      write(root = path, file = file, text = "generated")
    }
    write(root = path, file = "R/a.R", text = "a <- 1")
    write(root = private, file = "R/a.R", text = "a <- 1")
    testthat::test_that(
      desc = paste(text, "a file the repository does not have stays local"),
      code = {
        testthat::expect_length(
          object = .VerifyAI(path = path, private = private),
          n = 0L
        )
        testthat::expect_length(
          object = .VerifyChanges(path = path, private = private),
          n = 0L
        )
      }
    )
    testthat::test_that(
      desc = paste(text, "one the repository has, and that differs, is listed"),
      code = {
        write(root = private, file = "CLAUDE.md", text = "the project's own")
        write(root = private, file = "AGENTS.md", text = "generated")
        write(root = private, file = "NAMESPACE", text = "old")
        testthat::expect_equal(
          object = .VerifyAI(path = path, private = private),
          expected = c("CLAUDE.md" = "different")
        )
        testthat::expect_equal(
          object = .VerifyChanges(path = path, private = private),
          expected = c("CLAUDE.md" = "different")
        )
        # a missing local file is not a deletion
        unlink(x = file.path(path, "CLAUDE.md"))
        testthat::expect_length(
          object = .VerifyChanges(path = path, private = private),
          n = 0L
        )
      }
    )
    testthat::test_that(
      desc = paste(text, "Log() puts it under Edited"),
      code = {
        testthat::skip_if(condition = Sys.which(names = "git") == "")
        write(root = path, file = "CLAUDE.md", text = "generated")
        system2(
          command = "git",
          args = c("-C", shQuote(string = private), "init", "-q"),
          stdout = FALSE,
          stderr = FALSE
        )
        log_file <- suppressMessages(
          expr = Log(path = path, topic = "topic", private = private)
        )
        listed <- .VerifyLogFiles(log_file = log_file, project = "project")
        sent <- listed$file[listed$action == "send"]
        testthat::expect_true(object = "CLAUDE.md" %in% sent)
        testthat::expect_false(
          object = any(c("AGENTS.md", copilot, "NAMESPACE") %in% sent)
        )
        lines <- readLines(con = log_file)
        edited <- which(x = lines == "### Edited")
        generated <- which(x = startsWith(x = lines, prefix = "### Generated"))
        testthat::expect_true(
          object = which(x = lines == "- CLAUDE.md") %in%
            seq(from = edited, to = generated)
        )
      }
    )
    unlink(x = root, recursive = TRUE)
  },
  text = "test-rProject-verify-ai-dot"
)
