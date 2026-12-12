## ---- test-rProject-latex-clean-coauthor
lapply(
  X = 1,
  FUN = function(i,
                 text) {
    testthat::skip_on_cran()
    testthat::test_that(
      desc = paste(text, "loads changes and todonotes before the document"),
      code = {
        lines <- strsplit(
          x = .LatexCleanCoauthor(),
          split = "\n",
          fixed = TRUE
        )[[1]]
        testthat::expect_equal(
          object = lines,
          expected = c(
            "\\usepackage{changes}",
            "\\usepackage{todonotes}",
            "\\setlength{\\marginparwidth}{2cm}",
            "\\begin{document}"
          )
        )
      }
    )
  },
  text = "test-rProject-latex-clean-coauthor"
)
