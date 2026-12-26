## ---- test-rProject-conform-sim-make-dot
lapply(
  X = 1,
  FUN = function(i,
                 text) {
    testthat::test_that(
      desc = paste(text, "flags a .sim/make.sh that differs"),
      code = {
        root <- .TestProject()
        template <- list(
          root = system.file("template", package = "rProject")
        )
        source <- file.path(template$root, "once", "sim-make.sh")
        testthat::skip_if_not(condition = file.exists(source))
        dir.create(path = file.path(root, ".sim"))
        # no copy: nothing to flag (make project writes it)
        testthat::expect_equal(
          object = nrow(x = .ConformSimMake(path = root, template = template)),
          expected = 0L
        )
        file.copy(from = source, to = file.path(root, ".sim", "make.sh"))
        testthat::expect_equal(
          object = nrow(x = .ConformSimMake(path = root, template = template)),
          expected = 0L
        )
        # the project's own memory and time are not a difference
        own <- sub(
          pattern = "^#SBATCH --mem=.*$",
          replacement = "#SBATCH --mem=16G",
          x = readLines(con = source)
        )
        own <- sub(
          pattern = "^#SBATCH --time=.*$",
          replacement = "#SBATCH --time=24:00:00",
          x = own
        )
        # nor is the project's own list of data outputs
        own <- sub(
          pattern = "^CLEAN_DATA_FILES=.*$",
          replacement = "CLEAN_DATA_FILES=${CLEAN_DATA_FILES:-\"a.Rds\"}",
          x = own
        )
        testthat::expect_true(
          object = any(grepl(pattern = "a.Rds", x = own, fixed = TRUE))
        )
        testthat::expect_true(object = any(own != readLines(con = source)))
        writeLines(text = own, con = file.path(root, ".sim", "make.sh"))
        testthat::expect_equal(
          object = nrow(x = .ConformSimMake(path = root, template = template)),
          expected = 0L
        )
        # one more change is
        writeLines(
          text = c(own, "echo more"),
          con = file.path(root, ".sim", "make.sh")
        )
        testthat::expect_equal(
          object = nrow(x = .ConformSimMake(path = root, template = template)),
          expected = 1L
        )
        writeLines(text = "# own", con = file.path(root, ".sim", "make.sh"))
        rows <- .ConformSimMake(path = root, template = template)
        testthat::expect_equal(object = rows$file, expected = ".sim/make.sh")
        testthat::expect_equal(object = rows$class, expected = "decide")
        unlink(x = dirname(path = root), recursive = TRUE)
      }
    )
  },
  text = "test-rProject-conform-sim-make-dot"
)
