## ---- test-rProject-latex-clean-letter-dot
lapply(
  X = 1,
  FUN = function(i,
                 text) {
    body <- c(
      "\\providecommand{\\pp}[1]{p.~\\pg{#1}}",
      "\\makeatletter",
      "\\def\\revview{clean}",
      "\\@namedef{revpage@system}{6}",
      "\\@namedef{revpage@tab-1}{38}",
      "\\makeatother",
      "\\newcommand{\\revpagenote}{}",
      "See \\pp{system}, \\pp{tab-1}, page \\pg{system}, and \\pp{gone}."
    )
    letter <- paste(
      c("\\usepackage[letter]{.setup/latex/sty/rproject-revision}", body),
      collapse = "\n"
    )
    testthat::test_that(
      desc = paste(text, "writes the page numbers and drops the definitions"),
      code = {
        testthat::expect_equal(
          object = .LatexCleanLetter(text = letter),
          expected = paste(
            c(
              "\\usepackage[letter]{.setup/latex/sty/rproject-revision}",
              "\\providecommand{\\pp}[1]{p.~\\pg{#1}}",
              "\\def\\revview{clean}",
              "\\newcommand{\\revpagenote}{}",
              "See p.~6, p.~38, page 6, and p.~??."
            ),
            collapse = "\n"
          )
        )
      }
    )
    testthat::test_that(
      desc = paste(text, "does not change another document"),
      code = {
        other <- paste(body, collapse = "\n")
        testthat::expect_equal(
          object = .LatexCleanLetter(text = other),
          expected = other
        )
      }
    )
    testthat::test_that(
      desc = paste(text, "the clean text needs no page macro"),
      code = {
        clean <- .LatexCleanText(text = letter, view = "clean")
        testthat::expect_false(
          object = grepl(pattern = "rproject-revision", x = clean)
        )
        testthat::expect_true(
          object = grepl(pattern = "See p.~6,", x = clean, fixed = TRUE)
        )
      }
    )
  },
  text = "test-rProject-latex-clean-letter-dot"
)
