## ---- test-rProject-latex-clean-assets
lapply(
  X = 1,
  FUN = function(i,
                 text) {
    testthat::skip_on_cran()
    root <- .TestProject(pattern = "latex clean assets ")
    latex <- file.path(root, ".setup", "latex")
    dir.create(path = file.path(latex, "figures", "pdf"), recursive = TRUE)
    dir.create(path = file.path(latex, "figures", "png"), recursive = TRUE)
    dir.create(path = file.path(latex, "sty"), recursive = TRUE)
    dir.create(path = file.path(latex, "bib"), recursive = TRUE)
    file.create(file.path(latex, "figures", "pdf", "plot.pdf"))
    file.create(file.path(latex, "figures", "png", "plot.pdf"))
    file.create(file.path(latex, "sty", "local.sty"))
    file.create(file.path(latex, "bib", "bib.bib"))
    files <- file.path(
      ".setup",
      list.files(path = file.path(root, ".setup"), recursive = TRUE)
    )
    folder <- file.path(dirname(path = root), "out")
    dir.create(path = folder)
    out <- .LatexCleanAssets(
      text = paste(
        "\\usepackage{amsmath, local}",
        "\\includegraphics[width=2in]{.setup/latex/figures/pdf/plot.pdf}",
        "\\includegraphics{figures/png/plot}",
        "\\includegraphics{figures/pdf/plot.pdf}",
        "\\includegraphics{missing}",
        "\\addbibresource{bib/bib.bib}",
        sep = "\n"
      ),
      path = root,
      files = files,
      folder = folder
    )
    testthat::test_that(
      desc = paste(text, "copies the figures and styles and rewrites paths"),
      code = {
        testthat::expect_equal(
          object = out$text,
          expected = paste(
            "\\usepackage{amsmath, local}",
            "\\includegraphics[width=2in]{figures/plot.pdf}",
            "\\includegraphics{figures/2-plot.pdf}",
            "\\includegraphics{figures/plot.pdf}",
            "\\includegraphics{missing}",
            "\\addbibresource{bib.bib}",
            sep = "\n"
          )
        )
        testthat::expect_equal(object = out$missing, expected = "missing")
        testthat::expect_equal(
          object = out$bib,
          expected = normalizePath(path = file.path(latex, "bib", "bib.bib"))
        )
        testthat::expect_true(
          object = all(
            file.exists(
              file.path(
                folder,
                c("figures/plot.pdf", "figures/2-plot.pdf", "local.sty")
              )
            )
          )
        )
      }
    )
    unlink(x = dirname(path = root), recursive = TRUE)
  },
  text = "test-rProject-latex-clean-assets"
)
