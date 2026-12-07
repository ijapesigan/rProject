## ---- test-rProject-latex-clean-bib
lapply(
  X = 1,
  FUN = function(i,
                 text) {
    testthat::skip_on_cran()
    lines <- c(
      "@string{jrn = {Journal}}",
      "@article{a,",
      "  title = {A},",
      "}",
      "",
      "@Book{b,",
      "  title = {B},",
      "}",
      "@incollection{c,",
      "}"
    )
    testthat::test_that(
      desc = paste(text, "keeps the cited entries and the strings"),
      code = {
        testthat::expect_equal(
          object = .LatexCleanBib(lines = lines, keys = c("b", "x")),
          expected = c("@string{jrn = {Journal}}", lines[6:8])
        )
        testthat::expect_equal(
          object = .LatexCleanBib(lines = lines, keys = "*"),
          expected = lines
        )
        testthat::expect_equal(
          object = .LatexCleanBib(lines = "% nothing", keys = "a"),
          expected = character(length = 0L)
        )
        testthat::expect_equal(
          object = .LatexCleanBib(
            lines = lines[-1],
            keys = character(length = 0L)
          ),
          expected = character(length = 0L)
        )
      }
    )
  },
  text = "test-rProject-latex-clean-bib"
)
