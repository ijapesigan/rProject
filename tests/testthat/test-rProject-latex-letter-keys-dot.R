## ---- test-rProject-latex-letter-keys-dot
lapply(
  X = 1,
  FUN = function(i,
                 text) {
    testthat::test_that(
      desc = paste(text, "reads the pages and the keys without a page"),
      code = {
        tex <- tempfile(fileext = ".tex")
        writeLines(
          text = c(
            "\\usepackage[letter]{.setup/latex/sty/rproject-revision}",
            "\\makeatletter",
            "\\def\\revview{clean}",
            "\\@namedef{revpage@intro}{3}",
            "\\makeatother",
            "See \\pp{intro} and \\pg{method}. % \\pp{comment}",
            "\\newcommand{\\pp}[1]{p.~\\pg{#1}}"
          ),
          con = tex
        )
        keys <- .LatexLetterKeys(tex = tex)
        testthat::expect_true(object = keys$letter)
        testthat::expect_equal(object = keys$pages, expected = c(intro = "3"))
        testthat::expect_equal(object = keys$absent, expected = "method")
        testthat::expect_false(object = keys$stale)
        writeLines(
          text = c(
            "\\usepackage[clean]{.setup/latex/sty/rproject-revision}",
            "Page numbers come from an earlier build of the manuscript:"
          ),
          con = tex
        )
        keys <- .LatexLetterKeys(tex = tex)
        testthat::expect_false(object = keys$letter)
        testthat::expect_true(object = keys$stale)
        unlink(x = tex)
        testthat::expect_false(object = .LatexLetterKeys(tex = tex)$letter)
      }
    )
  },
  text = "test-rProject-latex-letter-keys-dot"
)
