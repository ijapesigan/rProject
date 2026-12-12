## ---- test-rProject-latex-word-comments-dot
lapply(
  X = 1,
  FUN = function(i,
                 text) {
    testthat::skip_on_cran()
    testthat::test_that(
      desc = paste(text, "writes each note as an environment"),
      code = {
        out <- .LatexWordComments(
          text = paste(
            "\\documentclass{article}",
            "% NOTE (Ann): Guide.",
            "\\begin{document}",
            "% NOTE (Bo): Check 5%,",
            "% NOTE (Bo): please.",
            "Text.",
            "\\end{document}",
            sep = "\n"
          )
        )
        testthat::expect_equal(
          object = out,
          expected = paste(
            "\\documentclass{article}",
            "",
            "\\begin{document}",
            "",
            "\\begin{rprojectnote}",
            "Ann",
            "",
            "Guide.",
            "\\end{rprojectnote}",
            "",
            "",
            "\\begin{rprojectnote}",
            "Bo",
            "",
            "Check 5\\%, please.",
            "\\end{rprojectnote}",
            "",
            "Text.",
            "\\end{document}",
            sep = "\n"
          )
        )
      }
    )
    testthat::test_that(
      desc = paste(text, "leaves a text without notes as it is"),
      code = {
        testthat::expect_equal(
          object = .LatexWordComments(text = "% a comment\nText."),
          expected = "% a comment\nText."
        )
      }
    )
  },
  text = "test-rProject-latex-word-comments-dot"
)
