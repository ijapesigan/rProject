## ---- test-rProject-template-once-dot
lapply(
  X = 1,
  FUN = function(i,
                 text) {
    testthat::test_that(
      desc = paste(text, "writes the root .gitignore once"),
      code = {
        root <- .TestProject()
        template <- system.file("template", package = "rProject")
        target <- file.path(root, ".gitignore")
        written <- .TemplateOnce(path = root, root = template, check = TRUE)
        testthat::expect_true(object = ".gitignore" %in% written)
        testthat::expect_false(object = file.exists(target))
        .TemplateOnce(path = root, root = template, check = FALSE)
        testthat::expect_true(
          object = ".setup/ai/" %in% readLines(con = target, warn = FALSE)
        )
        writeLines(text = "own", con = target)
        written <- .TemplateOnce(path = root, root = template, check = FALSE)
        testthat::expect_false(object = ".gitignore" %in% written)
        testthat::expect_equal(
          object = readLines(con = target),
          expected = "own"
        )
        unlink(x = dirname(path = root), recursive = TRUE)
      }
    )
    testthat::test_that(
      desc = paste(text, "the smoke test of a long name has no long line"),
      code = {
        template <- system.file("template", package = "rProject")
        lines <- gsub(
          pattern = "{{pkg}}",
          replacement = strrep(x = "a", times = 50L),
          x = readLines(
            con = file.path(template, "once", "test-pkg-smoke.R"),
            warn = FALSE
          ),
          fixed = TRUE
        )
        testthat::expect_true(object = all(nchar(x = lines) <= 80L))
      }
    )
  },
  text = "test-rProject-template-once-dot"
)
