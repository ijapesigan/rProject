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
      desc = paste(text, "a simulation gets the mover, its job, the split"),
      code = {
        root <- .TestProject(description = FALSE)
        template <- system.file("template", package = "rProject")
        files <- c("sim-move.sh", "sim-move-job.sh", "sim-split.sh")
        testthat::skip_if_not(
          condition = all(file.exists(file.path(template, "once", files)))
        )
        # no type, or another type: none of the three
        for (type in list(NULL, "cran", "talk")) {
          written <- .TemplateOnce(
            path = root,
            root = template,
            check = TRUE,
            type = type
          )
          testthat::expect_false(
            object = any(file.path(".sim", files) %in% written)
          )
        }
        # a "man" project that is not a simulation: none of the three
        written <- .TemplateOnce(
          path = root,
          root = template,
          check = TRUE,
          type = "man"
        )
        testthat::expect_false(
          object = any(file.path(".sim", files) %in% written)
        )
        testthat::expect_false(
          object = dir.exists(paths = file.path(root, ".sim"))
        )
        .TemplateOnce(path = root, root = template, check = FALSE, type = "man")
        testthat::expect_false(
          object = any(file.exists(file.path(root, ".sim", files)))
        )
        # .sim/README.md marks a simulation; another type with it: none
        writeLines(
          text = "# Simulation",
          con = file.path(root, ".sim", "README.md")
        )
        for (type in list(NULL, "cran", "talk")) {
          written <- .TemplateOnce(
            path = root,
            root = template,
            check = TRUE,
            type = type
          )
          testthat::expect_false(
            object = any(file.path(".sim", files) %in% written)
          )
        }
        written <- .TemplateOnce(
          path = root,
          root = template,
          check = TRUE,
          type = "man"
        )
        testthat::expect_true(
          object = all(file.path(".sim", files) %in% written)
        )
        testthat::expect_false(
          object = any(file.exists(file.path(root, ".sim", files)))
        )
        .TemplateOnce(path = root, root = template, check = FALSE, type = "man")
        for (file in files) {
          testthat::expect_identical(
            object = readLines(con = file.path(root, ".sim", file)),
            expected = readLines(con = file.path(template, "once", file))
          )
          # Windows has no executable bit
          if (.Platform$OS.type == "unix") {
            testthat::expect_equal(
              object = unname(obj = file.access(
                names = file.path(root, ".sim", file),
                mode = 1L
              )),
              expected = 0L
            )
          }
        }
        # a project's own copy stays
        writeLines(text = "# own", con = file.path(root, ".sim", files[1]))
        testthat::expect_length(
          object = .TemplateOnce(
            path = root,
            root = template,
            check = FALSE,
            type = "man"
          ),
          n = 0L
        )
        testthat::expect_equal(
          object = readLines(con = file.path(root, ".sim", files[1])),
          expected = "# own"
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
