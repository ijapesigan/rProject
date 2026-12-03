## ---- test-rProject-latex-clean-find
lapply(
  X = 1,
  FUN = function(i,
                 text) {
    testthat::skip_on_cran()
    root <- .TestProject(pattern = "latex clean find ")
    figures <- file.path(root, ".setup", "latex", "figures", "pdf")
    dir.create(path = figures, recursive = TRUE)
    file.create(file.path(figures, "plot.pdf"))
    files <- file.path(
      ".setup",
      list.files(path = file.path(root, ".setup"), recursive = TRUE)
    )
    found <- normalizePath(path = file.path(figures, "plot.pdf"))
    testthat::test_that(
      desc = paste(text, "finds a file as latexmkrc does"),
      code = {
        testthat::expect_equal(
          object = .LatexCleanFind(
            name = ".setup/latex/figures/pdf/plot.pdf",
            path = root,
            files = files
          ),
          expected = found
        )
        testthat::expect_equal(
          object = .LatexCleanFind(
            name = "figures/pdf/plot",
            path = root,
            files = files,
            ext = c(".png", ".pdf")
          ),
          expected = found
        )
        testthat::expect_equal(
          object = .LatexCleanFind(name = found, path = root, files = files),
          expected = found
        )
        testthat::expect_true(
          object = is.na(
            x = .LatexCleanFind(
              name = "graphicx.sty",
              path = root,
              files = files
            )
          )
        )
        testthat::expect_true(
          object = is.na(
            x = .LatexCleanFind(
              name = "C:\\no-such-folder\\plot.pdf",
              path = root,
              files = files
            )
          )
        )
      }
    )
    unlink(x = dirname(path = root), recursive = TRUE)
  },
  text = "test-rProject-latex-clean-find"
)
