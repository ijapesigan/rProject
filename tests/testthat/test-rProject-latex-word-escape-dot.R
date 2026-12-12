## ---- test-rProject-latex-word-escape-dot
lapply(
  X = 1,
  FUN = function(i,
                 text) {
    testthat::skip_on_cran()
    testthat::test_that(
      desc = paste(text, "escapes the LaTeX markup"),
      code = {
        testthat::expect_equal(
          object = .LatexWordEscape(x = "\\added{a} 5% $x_1^2$ & #3 ~"),
          expected = paste0(
            "\\textbackslash{}added\\{a\\} 5\\% \\$x\\_1\\textasciicircum{}2",
            "\\$ \\& \\#3 \\textasciitilde{}"
          )
        )
      }
    )
  },
  text = "test-rProject-latex-word-escape-dot"
)
