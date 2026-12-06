## ---- test-rProject-conform-references-dot
lapply(
  X = 1,
  FUN = function(i,
                 text) {
    testthat::test_that(
      desc = paste(text, "flags a references Rtex outside rProject"),
      code = {
        root <- .TestProject(name = "refPkg")
        latex <- file.path(root, ".setup", "latex")
        dir.create(path = latex, recursive = TRUE)
        writeLines(
          text = "\\nocite{*}",
          con = file.path(latex, "refPkg-zzz-references.Rtex")
        )
        rows <- .ConformReferences(path = root)
        testthat::expect_equal(
          object = rows$file,
          expected = ".setup/latex/refPkg-zzz-references.Rtex"
        )
        testthat::expect_equal(object = rows$rule, expected = "references-rtex")
        unlink(x = dirname(path = root), recursive = TRUE)
      }
    )
    testthat::test_that(
      desc = paste(text, "accepts a project without one, and rProject"),
      code = {
        root <- .TestProject(name = "refPkg")
        testthat::expect_equal(
          object = nrow(x = .ConformReferences(path = root)),
          expected = 0L
        )
        unlink(x = dirname(path = root), recursive = TRUE)
        root <- .TestProject(name = "rProject")
        latex <- file.path(root, ".setup", "latex")
        dir.create(path = latex, recursive = TRUE)
        writeLines(
          text = "\\nocite{*}",
          con = file.path(latex, "rProject-zzz-references.Rtex")
        )
        testthat::expect_equal(
          object = nrow(x = .ConformReferences(path = root)),
          expected = 0L
        )
        unlink(x = dirname(path = root), recursive = TRUE)
      }
    )
  },
  text = "test-rProject-conform-references-dot"
)
