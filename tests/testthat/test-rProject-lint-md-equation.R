## ---- test-rProject-lint-md-equation
lapply(
  X = 1,
  FUN = function(i,
                 text) {
    testthat::skip_on_cran()
    testthat::test_that(
      desc = paste(text, "flags a bare display environment"),
      code = {
        root <- .TestLintProject(
          files = list(
            "vignettes/a.Rmd" = c(
              "# T", "", "\\begin{equation}", "  x = 1", "\\end{equation}"
            ),
            ".setup/vignettes/b.Rmd.orig" = c("# T", "", "  \\begin{align*}")
          )
        )
        rows <- .LintMdEquation(path = root)
        testthat::expect_equal(
          object = sum(rows$rule == "md-equation"),
          expected = 2L
        )
        testthat::expect_true(object = 3L %in% rows$line)
        unlink(x = dirname(path = root), recursive = TRUE)
      }
    )
    testthat::test_that(
      desc = paste(text, "passes $$ blocks and code blocks"),
      code = {
        root <- .TestLintProject(
          files = list(
            "vignettes/a.Rmd" = c(
              "# T", "", "$$", "\\begin{aligned}", "x &= 1", "\\end{aligned}",
              "$$", "", "$$", "\\begin{equation}", "x = 1", "\\end{equation}",
              "$$", "", "```latex", "\\begin{equation}", "\\end{equation}",
              "```"
            )
          )
        )
        rows <- .LintMdEquation(path = root)
        testthat::expect_false(object = any(rows$rule == "md-equation"))
        unlink(x = dirname(path = root), recursive = TRUE)
      }
    )
  },
  text = "test-rProject-lint-md-equation"
)
