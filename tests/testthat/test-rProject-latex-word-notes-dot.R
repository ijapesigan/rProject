## ---- test-rProject-latex-word-notes-dot
lapply(
  X = 1,
  FUN = function(i,
                 text) {
    testthat::skip_on_cran()
    testthat::test_that(
      desc = paste(text, "joins consecutive lines of one author"),
      code = {
        notes <- .LatexWordNotes(
          text = paste(
            "% NOTE (Ann): First,",
            "  %NOTE (Ann): second.",
            "% NOTE (Bo) third",
            "Text.",
            "% NOTE: no name",
            "% NOTES are not notes",
            "% a NOTE is not a note",
            sep = "\n"
          )
        )
        testthat::expect_equal(object = notes$first, expected = c(1L, 3L, 5L))
        testthat::expect_equal(object = notes$last, expected = c(2L, 3L, 5L))
        testthat::expect_equal(
          object = notes$author,
          expected = c("Ann", "Bo", "Note")
        )
        testthat::expect_equal(
          object = notes$text,
          expected = c("First, second.", "third", "no name")
        )
      }
    )
    testthat::test_that(
      desc = paste(text, "finds no notes"),
      code = {
        testthat::expect_equal(
          object = nrow(x = .LatexWordNotes(text = "% a comment\nText.")),
          expected = 0L
        )
      }
    )
  },
  text = "test-rProject-latex-word-notes-dot"
)
