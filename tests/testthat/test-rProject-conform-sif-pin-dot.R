## ---- test-rProject-conform-sif-pin-dot
lapply(
  X = 1,
  FUN = function(i,
                 text) {
    testthat::test_that(
      desc = paste(text, "a manuscript or a talk pins its image"),
      code = {
        root <- .TestProject()
        digest <- paste(rep(x = "a", times = 64L), collapse = "")
        pin <- paste0("REFERENCE=docker://ijapesigan/docs@sha256:", digest)
        # a package has no pull.sh
        testthat::expect_equal(
          object = nrow(x = .ConformSifPin(path = root, type = "package")),
          expected = 0L
        )
        # a manuscript and a talk need one
        rows <- .ConformSifPin(path = root, type = "man")
        testthat::expect_equal(object = rows$file, expected = ".sif/pull.sh")
        testthat::expect_equal(object = rows$class, expected = "decide")
        testthat::expect_equal(
          object = nrow(x = .ConformSifPin(path = root, type = "talk")),
          expected = 1L
        )
        # a pull.sh with a tag is not a pin
        dir.create(path = file.path(root, ".sif"))
        writeLines(
          text = "apptainer pull x.sif docker://ijapesigan/docs:latest",
          con = file.path(root, ".sif", "pull.sh")
        )
        testthat::expect_equal(
          object = nrow(x = .ConformSifPin(path = root, type = "man")),
          expected = 1L
        )
        writeLines(text = pin, con = file.path(root, ".sif", "pull.sh"))
        testthat::expect_equal(
          object = nrow(x = .ConformSifPin(path = root, type = "man")),
          expected = 0L
        )
        # a pin in another type is flagged
        rows <- .ConformSifPin(path = root, type = "package")
        testthat::expect_equal(object = nrow(x = rows), expected = 1L)
        testthat::expect_true(
          object = grepl(pattern = "docs.sif", x = rows$message)
        )
        # an image built here needs no pull.sh
        unlink(x = file.path(root, ".sif", "pull.sh"))
        writeLines(text = "#", con = file.path(root, ".sif", "build.sh"))
        testthat::expect_equal(
          object = nrow(x = .ConformSifPin(path = root, type = "man")),
          expected = 0L
        )
        unlink(x = dirname(path = root), recursive = TRUE)
      }
    )
  },
  text = "test-rProject-conform-sif-pin-dot"
)
