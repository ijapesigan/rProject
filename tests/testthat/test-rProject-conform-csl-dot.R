## ---- test-rProject-conform-csl-dot
lapply(
  X = 1,
  FUN = function(i,
                 text) {
    testthat::skip_on_cran()
    apa <- paste0(
      "csl: https://raw.githubusercontent.com/",
      "citation-style-language/styles/master/apa.csl"
    )
    testthat::test_that(
      desc = paste(text, "finds a remote style and rewrites the line"),
      code = {
        root <- .TestLintProject(
          files = list(
            "vignettes/a.Rmd" = c("---", "title: A", apa, "---", "Text."),
            ".setup/vignettes/b.Rmd.orig" = c("---", apa, "---"),
            ".setup/readme/README.Rmd" = c("---", apa, "---"),
            ".setup/quarto/_quarto.yml" = c("project:", apa),
            ".setup/quarto/other.qmd" = c("---", apa, "---"),
            "vignettes/c.Rmd" = c(
              "---",
              "csl: https://example.org/chicago.csl",
              "---"
            ),
            "vignettes/d.Rmd" = c("---", "csl: apa.csl", "---")
          )
        )
        rows <- .ConformCsl(path = root)
        testthat::expect_true(object = all(rows$rule == "csl-remote"))
        testthat::expect_equal(
          object = sort(x = rows$file[rows$class == "fix"]),
          expected = sort(
            x = c(
              "vignettes/a.Rmd", ".setup/vignettes/b.Rmd.orig",
              ".setup/readme/README.Rmd", ".setup/quarto/_quarto.yml"
            )
          )
        )
        testthat::expect_equal(
          object = sort(x = rows$file[rows$class == "decide"]),
          expected = c(".setup/quarto/other.qmd", "vignettes/c.Rmd")
        )
        fix <- rows[rows$class == "fix", ]
        testthat::expect_true(object = all(fix$fix == "csl"))
        for (file in fix$file) {
          testthat::expect_true(
            object = .ConformCslWrite(path = root, file = file)
          )
        }
        testthat::expect_equal(
          object = readLines(con = file.path(root, "vignettes", "a.Rmd")),
          expected = c("---", "title: A", "csl: apa.csl", "---", "Text.")
        )
        testthat::expect_equal(
          object = readLines(
            con = file.path(root, ".setup", "quarto", "_quarto.yml")
          ),
          expected = c("project:", "csl: .setup/quarto/bib/apa.csl")
        )
        # nothing left to fix; the two for the user stay as they are
        again <- .ConformCsl(path = root)
        testthat::expect_equal(
          object = unique(x = again$class),
          expected = "decide"
        )
        testthat::expect_false(
          object = .ConformCslWrite(path = root, file = "vignettes/c.Rmd")
        )
        testthat::expect_false(
          object = .ConformCslWrite(path = root, file = "vignettes/d.Rmd")
        )
        unlink(x = dirname(path = root), recursive = TRUE)
      }
    )
  },
  text = "test-rProject-conform-csl-dot"
)
