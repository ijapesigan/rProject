## ---- test-rProject-local-only-check
lapply(
  X = 1,
  FUN = function(i,
                 text) {
    testthat::test_that(
      desc = paste(text, "nothing leaves a review or a local-only project"),
      code = {
        review <- .TestProject(name = "Review-X")
        cat(
          "type <- \"review\"\n",
          file = file.path(review, ".setup", "scripts", "project.R"),
          append = TRUE
        )
        local <- .TestProject(name = "localOnly")
        dir.create(path = file.path(local, ".setup", "repo"))
        writeLines(
          text = "none",
          con = file.path(local, ".setup", "repo", "private-github.md")
        )
        for (path in c(review, local)) {
          calls <- list(
            function() {
              .CheckLocalOnly(path = path)
            },
            function() {
              Send(path = path, topic = "x")
            },
            function() {
              Share(path = path, file = "x")
            },
            function() {
              SharePull(path = path, file = "x")
            },
            function() {
              Verify(path = path)
            },
            function() {
              Public(path = path)
            }
          )
          for (call in calls) {
            testthat::expect_error(object = call(), regexp = "local only")
          }
        }
        # any other project
        other <- .TestProject()
        testthat::expect_null(object = .CheckLocalOnly(path = other))
        for (path in c(review, local, other)) {
          unlink(x = dirname(path = path), recursive = TRUE)
        }
      }
    )
    testthat::test_that(
      desc = paste(text, "verify.sh refuses, and repo-status.sh is silent"),
      code = {
        testthat::skip_on_cran()
        testthat::skip_on_os(os = "windows")
        scripts <- system.file(
          "template",
          "package",
          "dot-setup",
          "scripts",
          package = "rProject"
        )
        review <- .TestProject(name = "Review-X")
        project_r <- file.path(review, ".setup", "scripts", "project.R")
        run <- function(script) {
          suppressWarnings(
            expr = system2(
              command = "bash",
              args = c(
                "-c",
                .ShellQuote(
                  x = paste0(
                    "cd ",
                    .ShellQuote(x = review),
                    " && ",
                    script
                  )
                )
              ),
              stdout = TRUE,
              stderr = TRUE
            )
          )
        }
        verify <- paste(
          "bash",
          .ShellQuote(x = file.path(scripts, "verify.sh"))
        )
        cat("type <- \"review\"\n", file = project_r, append = TRUE)
        out <- run(script = verify)
        testthat::expect_equal(
          object = attr(x = out, which = "status"),
          expected = 1L
        )
        testthat::expect_match(object = out[1], regexp = "local only")
        # another type, with no private repository
        writeLines(text = "project <- \"Review-X\"", con = project_r)
        dir.create(path = file.path(review, ".setup", "repo"))
        writeLines(
          text = "none",
          con = file.path(review, ".setup", "repo", "private-github.md")
        )
        out <- run(script = verify)
        testthat::expect_equal(
          object = attr(x = out, which = "status"),
          expected = 1L
        )
        testthat::expect_false(
          object = file.exists(file.path(review, ".verify"))
        )
        # the report: the work folder is the parent of the script's project
        file.copy(
          from = file.path(scripts, "repo-status.sh"),
          to = file.path(review, ".setup", "scripts")
        )
        out <- run(
          script = "SET=all DRIFT=1 bash .setup/scripts/repo-status.sh"
        )
        testthat::expect_false(
          object = any(grepl(pattern = "Review-X", x = out))
        )
        unlink(x = dirname(path = review), recursive = TRUE)
      }
    )
  },
  text = "test-rProject-local-only-check"
)
