## ---- test-rProject-latex-clean-text
lapply(
  X = 1,
  FUN = function(i,
                 text) {
    testthat::skip_on_cran()
    source <- paste(
      c(
        "\\documentclass{article}",
        "\\usepackage{amsmath}",
        "% begin revision support",
        "\\usepackage{todonotes, changes}",
        "\\newif\\ifrevclean",
        "\\revcleantrue",
        "% end revision support",
        "\\usepackage[final]{changes, booktabs}",
        "\\renewcommand{\\added}[2][]{#2}",
        "\\setlength {\\marginparwidth}{2cm}",
        "\\begin{document}",
        "% \\todo[inline]{private}",
        "a \\revlabel{k}\\added{b}\\deleted{c}.",
        "",
        "",
        "",
        "d",
        "\\end{document}"
      ),
      collapse = "\n"
    )
    testthat::test_that(
      desc = paste(text, "clean: accepts the changes and drops the support"),
      code = {
        testthat::expect_equal(
          object = .LatexCleanText(text = source, view = "clean"),
          expected = paste(
            c(
              "\\documentclass{article}",
              "\\usepackage{amsmath}",
              "\\usepackage[final]{booktabs}",
              "\\begin{document}",
              "a b.",
              "",
              "d",
              "\\end{document}"
            ),
            collapse = "\n"
          )
        )
      }
    )
    testthat::test_that(
      desc = paste(text, "tracked: switches the view and hides the notes"),
      code = {
        tracked <- .LatexCleanText(text = source, view = "tracked")
        has <- function(pattern) {
          grepl(pattern = pattern, x = tracked, fixed = TRUE)
        }
        testthat::expect_false(object = has(pattern = "revcleantrue"))
        testthat::expect_true(object = has(pattern = "\\added{b}"))
        testthat::expect_true(object = has(pattern = "\\renewcommand{\\todo}"))
        testthat::expect_false(object = grepl(pattern = "private", x = tracked))
        testthat::expect_true(
          object = grepl(
            pattern = "[tracked]{rproject-revision}",
            x = .LatexCleanText(
              text = paste0(
                "\\usepackage[clean]{rproject-revision}\n",
                "\\begin{document}"
              ),
              view = "tracked"
            ),
            fixed = TRUE
          )
        )
        # loaded by its path, as in a project
        by_path <- paste0(
          "\\usepackage[clean]{.setup/latex/sty/rproject-revision}\n",
          "\\begin{document}"
        )
        testthat::expect_true(
          object = grepl(
            pattern = "\\usepackage[tracked]{rproject-revision}",
            x = .LatexCleanText(text = by_path, view = "tracked"),
            fixed = TRUE
          )
        )
        testthat::expect_false(
          object = grepl(
            pattern = "rproject-revision",
            x = .LatexCleanText(text = by_path, view = "clean")
          )
        )
      }
    )
    testthat::test_that(
      desc = paste(text, "clean: stops when markup is left"),
      code = {
        testthat::expect_error(
          object = .LatexCleanText(text = "a \\added b", view = "clean"),
          regexp = "expected"
        )
      }
    )
  },
  text = "test-rProject-latex-clean-text"
)
