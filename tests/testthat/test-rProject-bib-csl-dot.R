## ---- test-rProject-bib-csl-dot
lapply(
  X = 1,
  FUN = function(i,
                 text) {
    testthat::skip_on_cran()
    testthat::test_that(
      desc = paste(text, "copies the style beside each bibliography"),
      code = {
        root <- .TestProject()
        testthat::expect_equal(
          object = length(x = .BibCsl(path = root)),
          expected = 0L
        )
        dir.create(path = file.path(root, "vignettes"))
        dir.create(path = file.path(root, ".setup", "quarto"))
        copies <- .BibCsl(path = root)
        testthat::expect_equal(
          object = copies,
          expected = c(
            file.path(root, "vignettes", "apa.csl"),
            file.path(root, ".setup", "quarto", "bib", "apa.csl")
          )
        )
        testthat::expect_true(object = all(file.exists(copies)))
        lines <- readLines(con = copies[1], warn = FALSE)
        testthat::expect_true(
          object = any(
            grepl(pattern = "APA Style 7th edition", x = lines, fixed = TRUE)
          )
        )
        # ASCII: the public "Non-ASCII Check" reads every file
        testthat::expect_false(
          object = any(
            grepl(pattern = "[^\\x01-\\x7F]", x = lines, perl = TRUE)
          )
        )
        # the Word copy uses the same file
        testthat::expect_equal(
          object = basename(path = .LatexWordCsl()[1]),
          expected = "apa.csl"
        )
        unlink(x = dirname(path = root), recursive = TRUE)
      }
    )
  },
  text = "test-rProject-bib-csl-dot"
)
