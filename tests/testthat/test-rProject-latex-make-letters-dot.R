## ---- test-rProject-latex-make-letters-dot
lapply(
  X = 1,
  FUN = function(i,
                 text) {
    testthat::test_that(
      desc = paste(text, "knits a letter again when the pages changed"),
      code = {
        root <- .TestProject()
        latex <- file.path(root, ".setup", "latex")
        knitted <- file.path(root, "detritus", "tex")
        dir.create(path = file.path(latex, "pdf"), recursive = TRUE)
        dir.create(path = knitted, recursive = TRUE)
        load <- "\\usepackage[letter]{.setup/latex/sty/rproject-revision}"
        writeLines(
          text = c(load, "% manuscript = \"paper\"", "\\pp{intro} \\pp{none}"),
          con = file.path(latex, "letter.Rtex")
        )
        writeLines(
          text = "\\usepackage[clean]{.setup/latex/sty/rproject-revision}",
          con = file.path(latex, "paper.Rtex")
        )
        file.copy(
          from = file.path(latex, "paper.Rtex"),
          to = file.path(knitted, "paper.tex")
        )
        # knitted in a clean build: no pages yet
        writeLines(
          text = c(load, "\\pp{intro} \\pp{none}"),
          con = file.path(knitted, "letter.tex")
        )
        writeLines(
          text = c("view,clean", "intro,3"),
          con = file.path(latex, "pdf", "paper-revpages.csv")
        )
        log <- new.env()
        log$calls <- character(length = 0L)
        run <- function() {
          testthat::with_mocked_bindings(
            code = .LatexMakeLetters(path = root, clean = FALSE),
            LatexKnit = function(path, file) {
              log$calls <- c(log$calls, paste("knit", file))
              writeLines(
                text = c(
                  load,
                  "\\@namedef{revpage@intro}{3}",
                  "\\pp{intro} \\pp{none}"
                ),
                con = file.path(knitted, "letter.tex")
              )
            },
            LatexCompile = function(path, clean, file) {
              log$calls <- c(log$calls, paste("compile", file))
            }
          )
        }
        # the letter only, once; the key without a \revlabel is named
        testthat::expect_warning(
          object = suppressMessages(expr = run()),
          regexp = "letter: no page .* for: none"
        )
        testthat::expect_equal(
          object = log$calls,
          expected = c("knit letter", "compile letter")
        )
        # the pages match now: nothing is knitted again
        log$calls <- character(length = 0L)
        suppressWarnings(expr = run())
        testthat::expect_equal(object = length(x = log$calls), expected = 0L)
        unlink(x = dirname(path = root), recursive = TRUE)
      }
    )
  },
  text = "test-rProject-latex-make-letters-dot"
)
