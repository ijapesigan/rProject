## ---- test-rProject-latex-clean-compile
lapply(
  X = 1,
  FUN = function(i,
                 text) {
    testthat::test_that(
      desc = paste(text, "reports errors and missing citations (slow)"),
      code = {
        .SkipSlow()
        testthat::skip_if(
          condition = Sys.which(names = "latexmk") == "",
          message = "latexmk not found"
        )
        folder <- tempfile(pattern = "latex clean compile ")
        dir.create(path = folder)
        document <- function(body, name) {
          writeLines(
            text = c(
              "\\documentclass{article}", "\\begin{document}", body,
              "\\end{document}"
            ),
            con = file.path(folder, name)
          )
        }
        document(body = "x", name = "good.tex")
        document(body = "\\cite{none} \\ref{no}", name = "undefined.tex")
        document(body = "\\undefinedmacro", name = "bad.tex")
        testthat::expect_equal(
          object = .LatexCleanCompile(tex = file.path(folder, "good.tex")),
          expected = character(length = 0L)
        )
        testthat::expect_true(
          object = length(
            x = .LatexCleanCompile(tex = file.path(folder, "undefined.tex"))
          ) > 0
        )
        testthat::expect_true(
          object = any(
            grepl(
              pattern = "^! ",
              x = .LatexCleanCompile(tex = file.path(folder, "bad.tex"))
            )
          )
        )
        unlink(x = folder, recursive = TRUE)
      }
    )
  },
  text = "test-rProject-latex-clean-compile"
)
