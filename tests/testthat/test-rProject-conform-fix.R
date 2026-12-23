## ---- test-rProject-conform-fix
lapply(
  X = 1,
  FUN = function(i,
                 text) {
    root <- .TestConform()
    tier_one <- ".setup/latex/preamble/preamble.tex"
    edited <- ".setup/latex/preamble/001-preamble-encoding.tex"
    unlink(
      x = file.path(
        root,
        c("vignettes/.gitignore", "inst/CITATION", "tests/testthat.R", tier_one)
      )
    )
    writeLines(text = "x", con = file.path(root, "main.tex"))
    dir.create(path = file.path(root, ".tmp-r"))
    cat("\n% mine\n", file = file.path(root, edited), append = TRUE)
    before <- readLines(con = file.path(root, edited))
    out <- suppressMessages(
      expr = ConformFix(
        path = root,
        topic = "conform",
        remove = TRUE
      )
    )
    log <- list.files(
      path = file.path(root, ".setup", "logs"),
      pattern = "-conform\\.md$"
    )
    lines <- readLines(con = out$log)
    testthat::test_that(
      desc = paste(text, "restores the files and removes the strays"),
      code = {
        testthat::expect_setequal(
          object = out$new,
          expected = c(
            "vignettes/.gitignore", "inst/CITATION", "tests/testthat.R",
            tier_one
          )
        )
        testthat::expect_true(
          object = all(file.exists(file.path(root, out$new)))
        )
        testthat::expect_equal(
          object = readLines(con = file.path(root, "tests/testthat.R")),
          expected = c(
            "library(testthat)",
            "library(conformPkg)",
            "",
            "test_check(\"conformPkg\")"
          )
        )
        testthat::expect_equal(object = out$overleaf, expected = "main.tex")
        testthat::expect_equal(object = out$local, expected = ".tmp-r/")
        testthat::expect_false(
          object = file.exists(file.path(root, "main.tex"))
        )
        testthat::expect_false(
          object = dir.exists(paths = file.path(root, ".tmp-r"))
        )
        # never overwrites an edited file
        testthat::expect_equal(
          object = readLines(con = file.path(root, edited)),
          expected = before
        )
        after <- suppressMessages(expr = Conform(path = root))
        testthat::expect_false(object = any(after$class == "fix"))
      }
    )
    testthat::test_that(
      desc = paste(text, "leaves no TODO placeholder in the log"),
      code = {
        testthat::expect_false(object = any(grepl(pattern = "TODO", x = lines)))
        testthat::expect_true(
          object = any(grepl(pattern = "^Spec: rProject", x = lines))
        )
      }
    )
    testthat::test_that(
      desc = paste(text, "writes the log section with the files of the send"),
      code = {
        testthat::expect_length(object = log, n = 1L)
        testthat::expect_true(
          object = any(
            grepl(pattern = "^## Structure audit additions", x = lines)
          )
        )
        testthat::expect_true(object = "- new: inst/CITATION" %in% lines)
        testthat::expect_true(
          object = "- delete in Overleaf: main.tex" %in% lines
        )
        testthat::expect_true(
          object = any(
            grepl(
              pattern = "create `vignettes/.gitignore` by hand",
              x = lines
            )
          )
        )
        testthat::expect_null(object = out$folder)
        # the files of the send: Send() reads them from the log
        listed <- .VerifyLogFiles(
          log_file = file.path(root, ".setup", "logs", log),
          project = "conformPkg"
        )
        testthat::expect_true(
          object = all(
            c(
              "inst/CITATION",
              file.path(".setup", "logs", log),
              ".setup/logs/index.md"
            ) %in% listed$file[listed$action == "send"]
          )
        )
        testthat::expect_false(object = "main.tex" %in% listed$file)
        # nothing left to fix
        testthat::expect_message(
          object = again <- ConformFix(path = root),
          regexp = "nothing to fix"
        )
        testthat::expect_null(object = again$log)
        testthat::expect_length(object = again$new, n = 0L)
      }
    )
  },
  text = "test-rProject-conform-fix"
)

lapply(
  X = 1,
  FUN = function(i,
                 text) {
    root <- .TestConform()
    suppressMessages(
      expr = Log(path = root, topic = "template", summary = "Template")
    )
    log <- list.files(
      path = file.path(root, ".setup", "logs"),
      pattern = "-template\\.md$"
    )
    unlink(x = file.path(root, "inst/CITATION"))
    first <- suppressMessages(
      expr = ConformFix(path = root, topic = "template")
    )
    testthat::test_that(
      desc = paste(text, "a log that was not pushed gets the section in place"),
      code = {
        testthat::expect_equal(
          object = basename(path = first$log),
          expected = log
        )
        text_log <- readLines(con = first$log)
        testthat::expect_true(object = "- inst/CITATION" %in% text_log)
        testthat::expect_false(
          object = any(grepl(pattern = "^## Fix-up", x = text_log))
        )
      }
    )
    index <- file.path(root, ".setup", "logs", "index.md")
    lines <- readLines(con = index)
    writeLines(
      text = sub(
        pattern = "(pending)",
        replacement = "abc1234",
        x = lines,
        fixed = TRUE
      ),
      con = index
    )
    unlink(x = file.path(root, "vignettes/.gitignore"))
    second <- suppressMessages(
      expr = ConformFix(path = root, topic = "template")
    )
    testthat::test_that(
      desc = paste(text, "a pushed log gets a fix-up"),
      code = {
        text_log <- readLines(con = second$log)
        testthat::expect_true(object = "- vignettes/.gitignore" %in% text_log)
        testthat::expect_true(
          object = any(
            grepl(pattern = "^## Fix-up: Fix-up: structure audit", x = text_log)
          )
        )
        testthat::expect_equal(
          object = sum(
            grepl(pattern = "^## Structure audit additions", x = text_log)
          ),
          expected = 2L
        )
      }
    )
  },
  text = "test-rProject-conform-fix"
)

lapply(
  X = 1,
  FUN = function(i,
                 text) {
    root <- .TestConform()
    reference <- .TestConform(name = "refPkg", public = "ijapesigan/refPkg")
    writeLines(
      text = c("refPkg citation", "line"),
      con = file.path(reference, "inst", "CITATION")
    )
    unlink(x = file.path(root, c("inst/CITATION", "vignettes/.gitignore")))
    writeLines(text = "x", con = file.path(root, "inst", "CITATION"))
    unlink(x = file.path(root, "inst", "CITATION"))
    out <- suppressMessages(
      expr = ConformFix(path = root, reference = reference)
    )
    testthat::test_that(
      desc = paste(text, "writes from the reference with the project's name"),
      code = {
        testthat::expect_equal(
          object = readLines(con = file.path(root, "inst", "CITATION")),
          expected = c("conformPkg citation", "line")
        )
        testthat::expect_true(object = "inst/CITATION" %in% out$new)
      }
    )
    testthat::test_that(
      desc = paste(text, ".ConformWrite() never overwrites"),
      code = {
        rows <- .ConformRow(
          rule = "required-file",
          class = "fix",
          file = c("inst/CITATION", "main.tex", "gone.tex", "gone/"),
          message = "x",
          fix = c(
            "default",
            "remove-overleaf",
            "remove-overleaf",
            "remove-local"
          )
        )
        writeLines(text = "mine", con = file.path(root, "inst", "CITATION"))
        done <- .ConformWrite(
          path = root,
          rows = rows,
          reference = NULL,
          template = .ConformTemplate(path = root)
        )
        testthat::expect_length(
          object = unlist(x = done[c("new", "overleaf", "local")]),
          n = 0L
        )
        testthat::expect_length(object = done$kept, n = 3L)
        testthat::expect_equal(
          object = readLines(con = file.path(root, "inst", "CITATION")),
          expected = "mine"
        )
      }
    )
    testthat::test_that(
      desc = paste(text, "defaults: pkgdown from the public repository"),
      code = {
        yml <- .ConformDefault(
          path = root,
          file = ".setup/pkgdown/_pkgdown.yml"
        )
        testthat::expect_true(
          object = "url: https://ijapesigan.github.io/conformPkg/" %in% yml
        )
        testthat::expect_true(object = "  - conformPkg" %in% yml)
        unlink(x = file.path(root, ".setup", "repo", "public-github.md"))
        yml <- .ConformDefault(
          path = root,
          file = ".setup/pkgdown/_pkgdown.yml"
        )
        testthat::expect_false(object = any(grepl(pattern = "^url:", x = yml)))
        testthat::expect_null(object = .ConformDefault(path = root, file = "x"))
        testthat::expect_equal(
          object = .ConformDefault(path = root, file = "vignettes/.gitignore"),
          expected = "*.Rds"
        )
        testthat::expect_true(
          object = length(
            x = .ConformDefault(path = root, file = "inst/CITATION")
          ) > 5L
        )
      }
    )
  },
  text = "test-rProject-conform-fix"
)

lapply(
  X = 1,
  FUN = function(i,
                 text) {
    root <- .TestConform()
    writeLines(text = "x", con = file.path(root, "main.tex"))
    dir.create(
      path = file.path(root, ".setup", "r-dependencies", "wald"),
      recursive = TRUE
    )
    dir.create(path = file.path(root, ".setup", "cpp"), showWarnings = FALSE)
    cpp <- file.path(root, ".setup", "cpp", "wald-x-dot.cpp")
    writeLines(text = "", con = cpp)
    unlink(x = file.path(root, "inst/CITATION"))
    first <- suppressMessages(
      expr = ConformFix(path = root)
    )
    testthat::test_that(
      desc = paste(text, "strays are kept without remove = TRUE"),
      code = {
        testthat::expect_true(object = file.exists(file.path(root, "main.tex")))
        testthat::expect_equal(object = first$kept, expected = "main.tex")
        testthat::expect_equal(object = first$new, expected = "inst/CITATION")
      }
    )
    testthat::test_that(
      desc = paste(text, "a locked copy is never removed"),
      code = {
        rows <- .ConformRow(
          rule = "stray",
          class = "fix",
          file = "R/wald-ci-dot.R",
          message = "x",
          fix = "remove-overleaf"
        )
        writeLines(text = "x", con = file.path(root, "R", "wald-ci-dot.R"))
        writeLines(
          text = "x",
          con = file.path(
            root,
            ".setup",
            "r-dependencies",
            "wald",
            "wald-ci-dot.R"
          )
        )
        done <- .ConformWrite(
          path = root,
          rows = rows,
          reference = NULL,
          template = .ConformTemplate(path = root),
          remove = TRUE
        )
        testthat::expect_equal(object = done$kept, expected = "R/wald-ci-dot.R")
        testthat::expect_true(
          object = file.exists(file.path(root, "R", "wald-ci-dot.R"))
        )
        testthat::expect_true(object = file.exists(cpp))
      }
    )
    testthat::test_that(
      desc = paste(text, "decide rows are never applied"),
      code = {
        rows <- .ConformRow(
          rule = "required-file",
          class = "decide",
          file = c("inst/CITATION", "main.tex"),
          message = "x",
          fix = c("default", "remove-overleaf")
        )
        unlink(x = file.path(root, "inst/CITATION"))
        done <- .ConformWrite(
          path = root,
          rows = rows,
          reference = NULL,
          template = .ConformTemplate(path = root),
          remove = TRUE
        )
        testthat::expect_length(object = unlist(x = done), n = 0L)
        testthat::expect_false(
          object = file.exists(file.path(root, "inst/CITATION"))
        )
        testthat::expect_true(object = file.exists(file.path(root, "main.tex")))
      }
    )
    testthat::test_that(
      desc = paste(
        text,
        "the log lists the files of the send"
      ),
      code = {
        log <- readLines(con = first$log)
        testthat::expect_true(object = "- inst/CITATION" %in% log)
        testthat::expect_true(
          object = "### Files in this change set" %in% log
        )
        # library copies are regular files; only the bibliographies link
        testthat::expect_equal(
          object = .ConformLinked(
            file = c(
              ".setup/r-dependencies/w/x.R",
              "R/a.R",
              ".setup/latex/bib/bib.bib"
            )
          ),
          expected = c(FALSE, FALSE, TRUE)
        )
      }
    )
  },
  text = "test-rProject-conform-fix"
)
