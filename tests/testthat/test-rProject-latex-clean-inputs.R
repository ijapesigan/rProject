## ---- test-rProject-latex-clean-inputs
lapply(
  X = 1,
  FUN = function(i,
                 text) {
    testthat::skip_on_cran()
    root <- .TestProject(pattern = "latex clean inputs ")
    latex <- file.path(root, ".setup", "latex", "parts")
    dir.create(path = latex, recursive = TRUE)
    writeLines(
      text = "outer \\input{inner}",
      con = file.path(latex, "outer.tex")
    )
    writeLines(text = "inner", con = file.path(latex, "inner.tex"))
    files <- file.path(
      ".setup",
      list.files(path = file.path(root, ".setup"), recursive = TRUE)
    )
    testthat::test_that(
      desc = paste(text, "inlines project inputs, nested, and keeps others"),
      code = {
        testthat::expect_equal(
          object = .LatexCleanInputs(
            text = "a \\input{parts/outer} \\include{inner} \\input{epsf}",
            path = root,
            files = files
          ),
          expected = paste0(
            "a outer inner \\clearpage\ninner\n\\clearpage \\input{epsf}"
          )
        )
      }
    )
    unlink(x = dirname(path = root), recursive = TRUE)
  },
  text = "test-rProject-latex-clean-inputs"
)
