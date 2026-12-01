## ---- test-rProject-latex-clean-keys
lapply(
  X = 1,
  FUN = function(i,
                 text) {
    testthat::skip_on_cran()
    folder <- tempfile(pattern = "latex clean keys ")
    dir.create(path = folder)
    writeLines(
      text = c(
        "<bcf:section number=\"0\">",
        "  <bcf:citekey order=\"1\" intorder=\"1\">Smith-2020</bcf:citekey>",
        "  <bcf:citekey order=\"2\" intorder=\"1\">Jones-2021</bcf:citekey>"
      ),
      con = file.path(folder, "a.bcf")
    )
    writeLines(
      text = c("\\relax", "\\citation{Jones-2021,Lee-2019}"),
      con = file.path(folder, "b.aux")
    )
    testthat::test_that(
      desc = paste(text, "reads the cited keys of .bcf and .aux files"),
      code = {
        testthat::expect_equal(
          object = .LatexCleanKeys(files = file.path(folder, c("a", "b", "c"))),
          expected = c("Smith-2020", "Jones-2021", "Lee-2019")
        )
      }
    )
    unlink(x = folder, recursive = TRUE)
  },
  text = "test-rProject-latex-clean-keys"
)
