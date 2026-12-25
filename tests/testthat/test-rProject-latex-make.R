## ---- test-rProject-latex-make
lapply(
  X = 1,
  FUN = function(i,
                 text) {
    testthat::test_that(
      desc = paste(text, "says so and does nothing without .setup/latex"),
      code = {
        root <- .TestProject()
        testthat::expect_message(
          object = LatexMake(path = root),
          regexp = "\\.setup/latex does not exist"
        )
        testthat::expect_false(
          object = dir.exists(paths = file.path(root, "detritus"))
        )
        unlink(x = dirname(path = root), recursive = TRUE)
      }
    )
    testthat::test_that(
      desc = paste(text, "stops when the PDF build fails"),
      code = {
        root <- .TestProject()
        dir.create(
          path = file.path(root, ".setup", "latex", "bib"),
          recursive = TRUE
        )
        file.create(file.path(root, ".setup", "latex", "bib", "bib.bib"))
        testthat::with_mocked_bindings(
          code = testthat::expect_error(
            object = LatexMake(path = root),
            regexp = "LaTeX failed"
          ),
          LatexKnit = function(...) {
            NULL
          },
          LatexTikzCompile = function(...) {
            NULL
          },
          LatexCompile = function(...) {
            stop("LaTeX failed", call. = FALSE)
          }
        )
        unlink(x = dirname(path = root), recursive = TRUE)
      }
    )
    testthat::test_that(
      desc = paste(text, "stops when a document does not knit"),
      code = {
        root <- .TestProject()
        dir.create(
          path = file.path(root, ".setup", "latex", "bib"),
          recursive = TRUE
        )
        file.create(file.path(root, ".setup", "latex", "bib", "bib.bib"))
        testthat::with_mocked_bindings(
          code = testthat::expect_error(
            object = LatexMake(path = root),
            regexp = "a test failed"
          ),
          LatexKnit = function(...) {
            stop("a test failed", call. = FALSE)
          },
          LatexTikzCompile = function(...) {
            NULL
          },
          LatexCompile = function(...) {
            NULL
          }
        )
        unlink(x = dirname(path = root), recursive = TRUE)
      }
    )
    testthat::test_that(
      desc = paste(text, "knits and compiles a document (slow)"),
      code = {
        .SkipSlow()
        testthat::skip_if(condition = Sys.which(names = "latexmk") == "")
        root <- .TestProject()
        dir.create(path = file.path(root, ".setup", "latex"), recursive = TRUE)
        writeLines(
          text = c(
            "\\documentclass{article}",
            "\\begin{document}",
            "Hello.",
            "\\end{document}"
          ),
          con = file.path(root, ".setup", "latex", "testProject-test.tex")
        )
        suppressMessages(expr = suppressWarnings(expr = LatexMake(path = root)))
        testthat::expect_true(
          object = length(
            x = list.files(
              path = root,
              pattern = "\\.pdf$",
              recursive = TRUE,
              all.files = TRUE
            )
          ) > 0L
        )
        unlink(x = dirname(path = root), recursive = TRUE)
      }
    )
    testthat::test_that(
      desc = paste(text, "gives a letter its pages in one build (slow)"),
      code = {
        .SkipSlow()
        testthat::skip_if(condition = Sys.which(names = "latexmk") == "")
        sty <- system.file(
          "template",
          "man",
          "dot-setup",
          "latex",
          "sty",
          "rproject-revision.sty",
          package = "rProject"
        )
        helper <- system.file(
          "template",
          "common",
          "dot-setup",
          "r-miscellaneous",
          "texHelper",
          package = "rProject"
        )
        testthat::skip_if_not(condition = file.exists(sty))
        root <- .TestProject()
        latex <- file.path(root, ".setup", "latex")
        dir.create(path = file.path(latex, "bib"), recursive = TRUE)
        dir.create(path = file.path(latex, "sty"))
        file.create(file.path(latex, "bib", "bib.bib"))
        file.copy(from = sty, to = file.path(latex, "sty"))
        load <- "{.setup/latex/sty/rproject-revision}"
        writeLines(
          text = c(
            "\\documentclass{article}",
            paste0("\\usepackage[clean]", load),
            "\\begin{document}",
            "The first page.\\newpage",
            "The second page.\\revlabel{intro}",
            "\\end{document}"
          ),
          con = file.path(latex, "testProject-manuscript.Rtex")
        )
        # the letter is knitted before the manuscript (alphabetical order)
        writeLines(
          text = c(
            "\\documentclass{article}",
            paste0("\\usepackage[letter]", load),
            "%% begin.rcode",
            "% #| label = \"pages\",",
            "% #| echo = FALSE,",
            "% #| results = \"asis\"",
            paste0(
              "% for (f in list.files(path = ",
              deparse(expr = helper),
              ", pattern = \"revision-pages\", full.names = TRUE)) {"
            ),
            "%   source(file = f)",
            "% }",
            "% cat(",
            "%   .RevisionPagesTex(",
            "%     pages = .RevisionPages(",
            "%       manuscript = \"testProject-manuscript\",",
            paste0("%       path = ", deparse(expr = latex)),
            "%     ),",
            "%     letter = knitr::current_input(dir = TRUE)",
            "%   ),",
            "%   sep = \"\\n\"",
            "% )",
            "%% end.rcode",
            "\\begin{document}",
            "See \\pp{intro} and \\pp{none}.",
            "\\revpagenote",
            "\\end{document}"
          ),
          con = file.path(latex, "testProject-letter.Rtex")
        )
        # the documents name the style file from the project root
        owd <- setwd(dir = root)
        said <- tryCatch(
          expr = testthat::capture_warnings(
            code = suppressMessages(expr = LatexMake(path = root))
          ),
          finally = setwd(dir = owd)
        )
        # the key without a \revlabel is named
        testthat::expect_true(
          object = any(
            grepl(
              pattern = "testProject-letter: no page .* for: none",
              x = said
            )
          )
        )
        knitted <- readLines(
          con = file.path(root, "detritus", "tex", "testProject-letter.tex")
        )
        testthat::expect_true(
          object = "\\@namedef{revpage@intro}{2}" %in% knitted
        )
        testthat::expect_true(
          object = file.exists(
            file.path(latex, "pdf", "testProject-letter.pdf")
          )
        )
        unlink(x = dirname(path = root), recursive = TRUE)
      }
    )
  },
  text = "test-rProject-latex-make"
)
