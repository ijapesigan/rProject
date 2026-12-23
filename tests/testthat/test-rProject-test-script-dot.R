## ---- test-rProject-test-script-dot
lapply(
  X = 1,
  FUN = function(i,
                 text) {
    testthat::test_that(
      desc = paste(text, "writes the script of a part"),
      code = {
        root <- tempfile(pattern = "script")
        dir.create(path = root)
        writeLines(
          text = c("Package: pkgParts", "Version: 0.0.1"),
          con = file.path(root, "DESCRIPTION")
        )
        script <- .TestScript(
          path = root,
          files = c("pkg-a", "pkg-b.c"),
          output = file.path(root, "part-1")
        )
        lines <- readLines(con = script)
        testthat::expect_true(
          object = any(grepl(pattern = "devtools::test", x = lines))
        )
        testthat::expect_true(
          object = any(
            grepl(
              pattern = "^(pkg-a|pkg-b\\\\.c)$",
              x = lines,
              fixed = TRUE
            )
          )
        )
        testthat::expect_silent(object = parse(file = script))
        script <- .TestScript(
          path = root,
          files = "pkg-a",
          output = file.path(root, "part-2"),
          lib = file.path(root, "library")
        )
        lines <- readLines(con = script)
        testthat::expect_true(
          object = any(grepl(pattern = "\"installed\"", x = lines))
        )
        testthat::expect_true(
          object = any(grepl(pattern = "\"pkgParts\"", x = lines))
        )
        testthat::expect_silent(object = parse(file = script))
        unlink(x = root, recursive = TRUE)
      }
    )
  },
  text = "test-rProject-test-script-dot"
)
