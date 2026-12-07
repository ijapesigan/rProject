## ---- test-rProject-revision-sty
lapply(
  X = 1,
  FUN = function(i,
                 text) {
    sty <- function(set) {
      system.file(
        "template",
        set,
        "dot-setup",
        "latex",
        "sty",
        "rproject-revision.sty",
        package = "rProject",
        mustWork = TRUE
      )
    }
    testthat::test_that(
      desc = paste(text, "is the same file in the man and talk sets"),
      code = {
        testthat::expect_identical(
          object = readLines(con = sty(set = "man")),
          expected = readLines(con = sty(set = "talk"))
        )
      }
    )
    testthat::test_that(
      desc = paste(text, "gives the letter the pages of both views (slow)"),
      code = {
        .SkipSlow()
        testthat::skip_if(
          condition = Sys.which(names = "pdflatex") == "",
          message = "pdflatex not found"
        )
        root <- tempfile(pattern = "revision")
        dir.create(path = file.path(root, "pdf"), recursive = TRUE)
        owd <- setwd(dir = root)
        on.exit(expr = setwd(dir = owd), add = TRUE)
        # where a project has it: latexmkrc does not search .setup/
        dir.create(
          path = file.path(root, ".setup", "latex", "sty"),
          recursive = TRUE
        )
        file.copy(
          from = sty(set = "man"),
          to = file.path(root, ".setup", "latex", "sty")
        )
        compile <- function(stem, lines) {
          writeLines(text = lines, con = paste0(stem, ".tex"))
          system2(
            command = "pdflatex",
            args = c(
              "-interaction=nonstopmode",
              "-halt-on-error",
              paste0(stem, ".tex")
            ),
            stdout = FALSE,
            stderr = FALSE
          )
        }
        for (view in c("clean", "tracked")) {
          status <- compile(
            stem = view,
            lines = c(
              "\\documentclass{article}",
              "\\usepackage{amsmath}",
              paste0(
                "\\usepackage[",
                view,
                "]{.setup/latex/sty/rproject-revision}"
              ),
              "\\begin{document}",
              "\\revlabel{first}One",
              "\\added{new \\textit{text} $\\boldsymbol{\\beta}$}",
              "\\replaced{after}{before}\\deleted{gone}.",
              "\\newpage",
              "\\begin{table}[t]\\revlabel{tab-one}\\caption{A}\\end{table}",
              "Two.",
              "\\end{document}"
            )
          )
          testthat::expect_equal(object = status, expected = 0L)
          testthat::expect_equal(
            object = readLines(con = paste0(view, "-revpages.csv")),
            expected = c(paste0("view,", view), "first,1", "tab-one,2")
          )
        }
        # the letter, with the definitions of the texHelper functions
        env <- new.env()
        helpers <- system.file(
          "template",
          "common",
          "dot-setup",
          "r-miscellaneous",
          "texHelper",
          package = "rProject",
          mustWork = TRUE
        )
        for (file in paste0(
          "texHelper-revision-pages-",
          c("dot.R", "tex-dot.R")
        )) {
          sys.source(file = file.path(helpers, file), envir = env)
        }
        file.copy(from = "clean-revpages.csv", to = "pdf")
        writeLines(text = "See \\pp{first} and \\pg{tab-one}.", con = "l.Rtex")
        tex <- env$.RevisionPagesTex(
          pages = env$.RevisionPages(manuscript = "clean", path = "."),
          letter = "l.Rtex"
        )
        testthat::expect_true(
          object = "\\newcommand{\\revpagenote}{}" %in% tex
        )
        status <- compile(
          stem = "letter",
          lines = c(
            "\\documentclass{article}",
            "\\usepackage[letter]{.setup/latex/sty/rproject-revision}",
            tex,
            "\\begin{document}",
            "\\revpagenote",
            readLines(con = "l.Rtex"),
            "\\end{document}"
          )
        )
        testthat::expect_equal(object = status, expected = 0L)
      }
    )
  },
  text = "test-rProject-revision-sty"
)
