## ---- test-rProject-latex-clean-comments
lapply(
  X = 1,
  FUN = function(i,
                 text) {
    testthat::skip_on_cran()
    testthat::test_that(
      desc = paste(text, "drops comment lines and cuts trailing comments"),
      code = {
        testthat::expect_equal(
          object = .LatexCleanComments(
            lines = c(
              "% a note",
              "  % \\todo{private}",
              "50\\% of b % note",
              "\\def\\x{y}% note",
              "c \\\\% note",
              "\\url{a%20b} d"
            )
          ),
          expected = c(
            "50\\% of b %",
            "\\def\\x{y}%",
            "c \\\\%",
            "\\url{a%20b} d"
          )
        )
      }
    )
    testthat::test_that(
      desc = paste(text, "keeps notes for the co-authors whole"),
      code = {
        testthat::expect_equal(
          object = .LatexCleanComments(
            lines = c(
              "% NOTE (Ivan): read \\added{this} first.",
              "  %NOTE: indented",
              "% NOTES are not notes",
              "% a NOTE in the middle",
              "text % NOTE trailing"
            )
          ),
          expected = c(
            "% NOTE (Ivan): read \\added{this} first.",
            "  %NOTE: indented",
            "text %"
          )
        )
      }
    )
    testthat::test_that(
      desc = paste(text, "keeps verbatim environments"),
      code = {
        testthat::expect_equal(
          object = .LatexCleanComments(
            lines = c(
              "\\begin{verbatim}", "% kept", "\\end{verbatim}", "% gone"
            )
          ),
          expected = c("\\begin{verbatim}", "% kept", "\\end{verbatim}")
        )
      }
    )
  },
  text = "test-rProject-latex-clean-comments"
)
