## ---- test-rProject-template-kept-dot
lapply(
  X = 1,
  FUN = function(i,
                 text) {
    testthat::test_that(
      desc = paste(text, "keeps texHelper only where a document calls it"),
      code = {
        root <- .TestProject()
        latex <- file.path(root, ".setup", "latex")
        dir.create(path = latex)
        files <- .TemplateFiles(type = "man")
        helper <- startsWith(
          x = files$path,
          prefix = ".setup/r-miscellaneous/texHelper/"
        )
        writeLines(
          text = "% cat(.PreambleBiblatex(path = path))",
          con = file.path(latex, "a.Rtex")
        )
        kept <- .TemplateKept(path = root, files = files)
        testthat::expect_equal(
          object = files$path[helper & kept],
          expected = files$path[helper & files$tier == "1"]
        )
        writeLines(
          text = "\\rinline{.FormatNum(x = 1)}",
          con = file.path(latex, "b.Rtex")
        )
        kept <- .TemplateKept(path = root, files = files)
        testthat::expect_true(object = all(kept[helper]))
        unlink(x = dirname(path = root), recursive = TRUE)
      }
    )
    testthat::test_that(
      desc = paste(text, "is the rule of .UploadSet() too"),
      code = {
        root <- .TestProject()
        files <- .TemplateFiles(type = "man")
        out <- .UploadSet(
          path = root,
          files = files$path,
          template = list(files = files)
        )
        testthat::expect_equal(
          object = out,
          expected = .TemplateKept(path = root, files = files)
        )
        testthat::expect_false(
          object = out[files$path == ".setup/scripts/.gitignore"]
        )
        testthat::expect_true(object = out[files$path == "Makefile"])
        unlink(x = dirname(path = root), recursive = TRUE)
      }
    )
  },
  text = "test-rProject-template-kept-dot"
)
