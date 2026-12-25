## ---- test-rProject-verify-changes
lapply(
  X = 1,
  FUN = function(i,
                 text) {
    root <- tempfile(pattern = "verifychanges")
    path <- file.path(root, "project")
    private <- file.path(root, "private")
    for (dir in c(path, private)) {
      dir.create(path = file.path(dir, "inst", "latexmk"), recursive = TRUE)
      writeLines(text = "same", con = file.path(dir, "R.R"))
    }
    writeLines(
      text = "local",
      con = file.path(path, "inst", "latexmk", "latexmkrc")
    )
    writeLines(
      text = "overleaf",
      con = file.path(private, "inst", "latexmk", "latexmkrc")
    )
    writeLines(text = "local", con = file.path(path, "latexmkrc"))
    writeLines(text = "overleaf", con = file.path(private, "latexmkrc"))
    # a knitted vignette (from .setup/vignettes/) and a hand-written one
    for (dir in c(path, private)) {
      dir.create(path = file.path(dir, "vignettes"))
      dir.create(path = file.path(dir, ".setup", "vignettes"), recursive = TRUE)
      writeLines(
        text = "orig",
        con = file.path(dir, ".setup", "vignettes", "a.Rmd.orig")
      )
    }
    writeLines(text = "knitted", con = file.path(path, "vignettes", "a.Rmd"))
    writeLines(text = "local", con = file.path(path, "vignettes", "b.Rmd"))
    writeLines(
      text = "overleaf",
      con = file.path(private, "vignettes", "b.Rmd")
    )
    # a cran project: the Makefile is kept in Overleaf (compared), a
    # workflow is written by make (skipped)
    for (dir in c(path, private)) {
      dir.create(path = file.path(dir, ".setup", "scripts"), recursive = TRUE)
      dir.create(
        path = file.path(dir, ".github", "workflows"),
        recursive = TRUE
      )
    }
    for (dir in c(path, private)) {
      writeLines(
        text = 'type <- "cran"',
        con = file.path(dir, ".setup", "scripts", "project.R")
      )
    }
    writeLines(text = "local", con = file.path(path, "Makefile"))
    writeLines(text = "overleaf", con = file.path(private, "Makefile"))
    workflow <- file.path(".github", "workflows", "make.yml")
    writeLines(text = "local", con = file.path(path, workflow))
    writeLines(text = "overleaf", con = file.path(private, workflow))
    writeLines(text = "local", con = file.path(path, ".github", ".gitignore"))
    writeLines(
      text = "overleaf",
      con = file.path(private, ".github", ".gitignore")
    )
    out <- rProject:::.VerifyChanges(path = path, private = private)
    testthat::test_that(
      desc = paste(text, "compares inst/latexmk/latexmkrc"),
      code = {
        testthat::expect_true(
          object = "inst/latexmk/latexmkrc" %in% names(x = out)
        )
      }
    )
    testthat::test_that(
      desc = paste(text, "skips the root latexmkrc that LatexCompile() writes"),
      code = {
        testthat::expect_false(object = "latexmkrc" %in% names(x = out))
        testthat::expect_false(object = "R.R" %in% names(x = out))
      }
    )
    testthat::test_that(
      desc = paste(text, "compares the Makefile, skips a generated workflow"),
      code = {
        testthat::expect_true(object = "Makefile" %in% names(x = out))
        testthat::expect_false(
          object = ".github/workflows/make.yml" %in% names(x = out)
        )
        testthat::expect_false(
          object = ".github/.gitignore" %in% names(x = out)
        )
      }
    )
    testthat::test_that(
      desc = paste(text, "compares hand-written vignettes, skips knitted ones"),
      code = {
        testthat::expect_true(object = "vignettes/b.Rmd" %in% names(x = out))
        testthat::expect_false(object = "vignettes/a.Rmd" %in% names(x = out))
      }
    )
    testthat::test_that(
      desc = paste(text, "skips the files of the data manifest"),
      code = {
        results <- file.path(".setup", "data-analysis", "results")
        dir.create(path = file.path(path, results), recursive = TRUE)
        dir.create(path = file.path(path, ".setup", "repo"))
        writeLines(text = "x", con = file.path(path, results, "fit.Rds"))
        writeLines(text = "x", con = file.path(path, results, "small.Rds"))
        testthat::expect_length(object = .DataTsvPaths(path = path), n = 0L)
        writeLines(
          text = c(
            "path\trelease\tasset\tbytes\tsha256\tdate",
            paste(
              file.path(results, "fit.Rds"),
              "2026-01-02-1",
              "asset",
              "2",
              "abc",
              "2026-01-02",
              sep = "\t"
            )
          ),
          con = file.path(path, ".setup", "repo", "data.tsv")
        )
        testthat::expect_equal(
          object = .DataTsvPaths(path = path),
          expected = file.path(results, "fit.Rds")
        )
        changes <- names(
          x = rProject:::.VerifyChanges(path = path, private = private)
        )
        testthat::expect_false(
          object = file.path(results, "fit.Rds") %in% changes
        )
        testthat::expect_true(
          object = file.path(results, "small.Rds") %in% changes
        )
        testthat::expect_true(object = ".setup/repo/data.tsv" %in% changes)
        unlink(
          x = file.path(path, ".setup", "data-analysis"),
          recursive = TRUE
        )
        unlink(x = file.path(path, ".setup", "repo"), recursive = TRUE)
      }
    )
    testthat::test_that(
      desc = paste(text, "skips the output of the Slurm jobs"),
      code = {
        dir.create(path = file.path(path, ".sim"))
        for (file in c("make.out", "make.err", "make.sh")) {
          writeLines(text = "local", con = file.path(path, ".sim", file))
        }
        sim <- names(
          x = rProject:::.VerifyChanges(path = path, private = private)
        )
        testthat::expect_true(object = ".sim/make.sh" %in% sim)
        testthat::expect_false(
          object = any(c(".sim/make.out", ".sim/make.err") %in% sim)
        )
      }
    )
    testthat::test_that(
      desc = paste(text, "compares the figures of a manuscript"),
      code = {
        figures <- file.path(".setup", "latex", "figures", "pdf")
        for (dir in c(path, private)) {
          dir.create(path = file.path(dir, figures), recursive = TRUE)
          writeLines(
            text = c("%PDF-1.4", "draw 1"),
            con = file.path(dir, figures, "changed.pdf")
          )
        }
        writeLines(
          text = c("%PDF-1.4", "draw 2"),
          con = file.path(path, figures, "changed.pdf")
        )
        # the same figure, drawn at another time
        writeLines(
          text = c("%PDF-1.4", "/CreationDate (D:2026)", "/ModDate (D:2026)"),
          con = file.path(path, figures, "same.pdf")
        )
        writeLines(
          text = c("%PDF-1.4", "/CreationDate (D:2027)", "/ModDate (D:2027)"),
          con = file.path(private, figures, "same.pdf")
        )
        writeLines(text = "new", con = file.path(path, figures, "new.pdf"))
        writeLines(text = "old", con = file.path(private, figures, "gone.png"))
        in_figures <- function() {
          out <- rProject:::.VerifyChanges(path = path, private = private)
          out[grepl(pattern = "figures/pdf/", x = names(x = out))]
        }
        # a package: figures are generated
        testthat::expect_length(object = in_figures(), n = 0L)
        for (dir in c(path, private)) {
          writeLines(
            text = 'type <- "man"',
            con = file.path(dir, ".setup", "scripts", "project.R")
          )
        }
        testthat::expect_setequal(
          object = basename(path = names(x = in_figures())),
          expected = c("changed.pdf", "new.pdf", "gone.png")
        )
      }
    )
    unlink(x = root, recursive = TRUE)
  },
  text = "test-rProject-verify-changes"
)
