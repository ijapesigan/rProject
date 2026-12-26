## ---- test-rProject-log-template-dot
lapply(
  X = 1,
  FUN = function(i,
                 text) {
    root <- tempfile(pattern = "logtemplate")
    specs <- file.path(root, ".setup", "ai", "specs")
    dir.create(path = specs, recursive = TRUE)
    template <- function(topic) {
      .LogTemplate(
        path = root,
        log = paste0("2026-12-26-", topic, ".md"),
        topic = topic,
        summary = "s",
        section = "## Files in this change set"
      )
    }
    testthat::test_that(
      desc = paste(text, "takes the spec of the topic only"),
      code = {
        old <- "2026-11-30-revision-audit-fixes.md"
        file.create(file.path(specs, c(old, "2026-12-26-audit-fixes.md")))
        testthat::expect_true(
          object = "Spec: .setup/ai/specs/2026-12-26-audit-fixes.md" %in%
            template(topic = "audit-fixes")
        )
        unlink(x = file.path(specs, "2026-12-26-audit-fixes.md"))
        testthat::expect_true(
          object = "Spec: TODO" %in% template(topic = "audit-fixes")
        )
        testthat::expect_true(
          object = paste0("Spec: .setup/ai/specs/", old) %in%
            template(topic = "revision-audit-fixes")
        )
      }
    )
    unlink(x = root, recursive = TRUE)
  },
  text = "test-rProject-log-template-dot"
)
