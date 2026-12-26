## ---- test-rProject-lint-rmd-csl
lapply(
  X = 1,
  FUN = function(i,
                 text) {
    testthat::skip_on_cran()
    url <- "https://example.org/styles/apa.csl"
    testthat::test_that(
      desc = paste(text, "flags what the rule forbids"),
      code = {
        root <- .TestLintProject(
          files = list(
            "vignettes/a.Rmd" = c("---", paste("csl:", url), "---"),
            ".setup/quarto/_quarto.yml" = paste0("bibliography: \"", url, "\"")
          )
        )
        rows <- .LintRmdCsl(path = root)
        testthat::expect_equal(
          object = sort(x = rows$file),
          expected = c(".setup/quarto/_quarto.yml", "vignettes/a.Rmd")
        )
        testthat::expect_true(object = all(rows$rule == "csl-remote"))
        testthat::expect_equal(
          object = rows$line[rows$file == "vignettes/a.Rmd"],
          expected = 2L
        )
        unlink(x = dirname(path = root), recursive = TRUE)
      }
    )
    testthat::test_that(
      desc = paste(text, "passes what the rule allows"),
      code = {
        root <- .TestLintProject(
          files = list(
            "vignettes/a.Rmd" = c(
              "---",
              "bibliography: \"vignettes.bib\"",
              "csl: apa.csl",
              "---",
              paste("See", url)
            )
          )
        )
        rows <- .LintRmdCsl(path = root)
        testthat::expect_equal(object = nrow(x = rows), expected = 0L)
        unlink(x = dirname(path = root), recursive = TRUE)
      }
    )
  },
  text = "test-rProject-lint-rmd-csl"
)
