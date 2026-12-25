## ---- test-rProject-conform-results-dot
lapply(
  X = 1,
  FUN = function(i,
                 text) {
    testthat::test_that(
      desc = paste(text, "flags a non-script file outside results/"),
      code = {
        root <- .TestProject()
        testthat::expect_equal(
          object = nrow(x = .ConformResults(path = root)),
          expected = 0L
        )
        analysis <- file.path(root, ".setup", "data-analysis")
        dir.create(
          path = file.path(analysis, "results"),
          recursive = TRUE
        )
        dir.create(path = file.path(analysis, "not-run"))
        for (file in c(
          "data-analysis-001.R",
          "notes.md",
          ".gitignore",
          "fit.Rds",
          "results/fit.Rds",
          "not-run/old.Rds"
        )) {
          writeLines(text = "x", con = file.path(analysis, file))
        }
        rows <- .ConformResults(path = root)
        testthat::expect_equal(
          object = rows$file,
          expected = ".setup/data-analysis/fit.Rds"
        )
        testthat::expect_equal(object = rows$rule, expected = "results-folder")
        testthat::expect_equal(object = rows$class, expected = "decide")
        unlink(x = dirname(path = root), recursive = TRUE)
      }
    )
  },
  text = "test-rProject-conform-results-dot"
)
