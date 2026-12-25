## ---- test-rProject-latex-clean-stale-dot
lapply(
  X = 1,
  FUN = function(i,
                 text) {
    testthat::test_that(
      desc = paste(text, "names what this run did not write and is old"),
      code = {
        root <- .TestProject()
        latex <- file.path(root, ".setup", "latex")
        clean <- file.path(latex, "clean")
        dir.create(path = clean, recursive = TRUE)
        for (stem in c("paper", "letter", "fresh", "gone")) {
          dir.create(path = file.path(clean, stem))
        }
        dir.create(path = file.path(clean, "paper-incoming"))
        dir.create(path = file.path(clean, "paper-word"))
        file.create(file.path(clean, c("letter.zip", ".gitignore")))
        old <- Sys.time() - 3600
        Sys.setFileTime(
          path = file.path(clean, c("paper", "letter", "letter.zip")),
          time = old
        )
        file.create(file.path(latex, c("paper.Rtex", "letter.tex")))
        file.create(file.path(latex, "fresh.Rtex"))
        Sys.setFileTime(
          path = file.path(latex, "fresh.Rtex"),
          time = old - 3600
        )
        testthat::expect_setequal(
          object = .LatexCleanStale(path = root, written = "paper"),
          expected = c("letter", "letter.zip", "gone")
        )
        testthat::expect_setequal(
          object = .LatexCleanStale(
            path = root,
            written = c("paper", "letter", "gone")
          ),
          expected = character(length = 0L)
        )
        testthat::expect_true(
          object = dir.exists(paths = file.path(clean, "gone"))
        )
        unlink(x = dirname(path = root), recursive = TRUE)
      }
    )
  },
  text = "test-rProject-latex-clean-stale-dot"
)
