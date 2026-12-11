## ---- test-rProject-latex-clean-resolve
lapply(
  X = 1,
  FUN = function(i,
                 text) {
    testthat::skip_on_cran()
    testthat::test_that(
      desc = paste(text, "accepts added, replaced, deleted, and highlight"),
      code = {
        testthat::expect_equal(
          object = .LatexCleanResolve(
            text = paste0(
              "a \\added[id=X]{b {c}} \\replaced{$x_{1}$}{$y$}",
              "\\deleted{d \\% e} \\highlight{f}"
            )
          ),
          expected = "a b {c} $x_{1}$ f"
        )
      }
    )
    testthat::test_that(
      desc = paste(text, "drops notes, anchors, comments, and nested notes"),
      code = {
        testthat::expect_equal(
          object = .LatexCleanResolve(
            text = paste0(
              "\\revlabel{k}\\added{x \\todo[inline]{note {n}}}",
              "\\comment{c} \\listofchanges[style=summary]",
              "\\definechangesauthor[color=red]{A}\\setdeletedmarkup{#1}y"
            )
          ),
          expected = "x  y"
        )
      }
    )
    testthat::test_that(
      desc = paste(text, "keeps text without markup and lookalike commands"),
      code = {
        testthat::expect_equal(
          object = .LatexCleanResolve(text = "\\addedvalue{a} \\todos b"),
          expected = "\\addedvalue{a} \\todos b"
        )
      }
    )
    testthat::test_that(
      desc = paste(text, "handles paragraphs inside a deletion"),
      code = {
        testthat::expect_equal(
          object = .LatexCleanResolve(
            text = "a\n\n\\deleted{b\n\nc}\n\nd \\replaced { e } { f }"
          ),
          expected = "a\n\n\n\nd  e "
        )
      }
    )
    testthat::test_that(
      desc = paste(text, "marks added and replaced text once, not highlight"),
      code = {
        testthat::expect_equal(
          object = .LatexCleanResolve(
            text = paste0(
              "\\added{a \\replaced{b}{c}} \\replaced{d}{e}",
              "\\added{ \\todo{f}}\\highlight{g \\added{h}}"
            ),
            blue = TRUE
          ),
          expected = "\\new{a b} \\new{d} g \\new{h}"
        )
      }
    )
  },
  text = "test-rProject-latex-clean-resolve"
)
