## ---- test-rProject-lint-tex-revision
lapply(
  X = 1,
  FUN = function(i,
                 text) {
    testthat::skip_on_cran()
    testthat::test_that(
      desc = paste(text, "flags a citation or a footnote in deleted text"),
      code = {
        root <- .TestLintProject(
          files = list(
            ".setup/latex/a.tex" = c(
              "Text \\deleted{gone \\parencite{a}} stays.",
              "\\replaced[id=A]{the new",
              "  text}{the old",
              "  text \\textcite{b}}",
              "\\deleted{a note\\footnote{c}}",
              "\\deleted{plain}"
            )
          )
        )
        rows <- .LintTexRevision(path = root)
        testthat::expect_equal(object = rows$line, expected = c(1L, 4L, 5L))
        testthat::expect_true(object = all(rows$rule == "tex-revision"))
        testthat::expect_true(object = all(rows$level == "warning"))
        unlink(x = dirname(path = root), recursive = TRUE)
      }
    )
    testthat::test_that(
      desc = paste(text, "passes the new side, added text, and comments"),
      code = {
        root <- .TestLintProject(
          files = list(
            ".setup/latex/a.tex" = c(
              "\\added{new \\parencite{a}\\footnote{b}}",
              "\\replaced{new \\parencite{a}}{old}",
              "% \\deleted{gone \\parencite{a}}",
              "\\renewcommand{\\deleted}[2][]{\\ignorespaces}",
              "\\deleted{open \\parencite{a}"
            )
          )
        )
        rows <- .LintTexRevision(path = root)
        testthat::expect_equal(object = nrow(x = rows), expected = 0L)
        unlink(x = dirname(path = root), recursive = TRUE)
      }
    )
    testthat::test_that(
      desc = paste(text, "is one of the checks of a manuscript"),
      code = {
        testthat::expect_true(
          object = ".LintTexRevision" %in% .LintChecks(type = "man")
        )
      }
    )
  },
  text = "test-rProject-lint-tex-revision"
)
