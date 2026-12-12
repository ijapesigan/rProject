## ---- test-rProject-latex-word
lapply(
  X = 1,
  FUN = function(i,
                 text) {
    testthat::skip_on_cran()
    tools <- Sys.which(names = c("pandoc", "latexmk", "pdftoppm"))
    testthat::skip_if(condition = any(!nzchar(x = tools)))
    root <- tempfile(pattern = "word")
    clean <- file.path(root, ".setup", "latex", "clean", "ms")
    dir.create(path = file.path(clean, "figures"), recursive = TRUE)
    grDevices::pdf(file = file.path(clean, "figures", "f.pdf"))
    graphics::plot(x = 1, y = 1)
    grDevices::dev.off()
    tex <- c(
      "\\documentclass{article}",
      "\\usepackage{graphicx}",
      "\\usepackage{tikz}",
      "\\title{A Title}",
      "\\author{Ann Lee}",
      "\\begin{document}",
      "\\maketitle",
      "% NOTE (Ann): Check \\added{this}",
      "% NOTE (Ann): and 50%.",
      "See Table~\\ref{tab:a} and Equation~\\ref{eq:a}.",
      "\\begin{equation}\\label{eq:a} a = b \\end{equation}",
      "\\begin{table}\\caption{Cap}\\label{tab:a}",
      "\\begin{tabular}{ll}x & 1 \\\\ y & 2 \\\\ \\end{tabular}\\end{table}",
      "\\begin{figure}\\includegraphics[width=2in]{figures/f.pdf}",
      "\\caption{Plot}\\end{figure}",
      "\\begin{figure}\\begin{tikzpicture}",
      "\\draw (0,0) -- (1,1);\\end{tikzpicture}",
      "\\caption{Path}\\end{figure}",
      "\\end{document}"
    )
    writeLines(text = tex, con = file.path(clean, "ms.tex"))
    docx <- suppressMessages(
      expr = LatexWord(path = root, file = "ms", latexclean = FALSE)
    )
    out <- dirname(path = docx)
    read <- .WordRead(docx = docx, changes = "accept")
    testthat::test_that(
      desc = paste(text, "writes the Word copy, the PDF, and the report"),
      code = {
        testthat::expect_true(object = file.exists(docx))
        testthat::expect_true(object = file.exists(file.path(out, "ms.pdf")))
        testthat::expect_length(
          object = list.files(path = file.path(out, "versions")),
          n = 1L
        )
        testthat::expect_equal(
          object = readLines(con = file.path(out, "report.txt"))[1:2],
          expected = c("tables: 1", "figures: 2")
        )
      }
    )
    testthat::test_that(
      desc = paste(text, "keeps the numbers and the table"),
      code = {
        testthat::expect_true(
          object = "See Table 1 and Equation 1." %in% gsub(
            pattern = "\u00a0",
            replacement = " ",
            x = read$text
          )
        )
        testthat::expect_true(object = any(read$table))
      }
    )
    testthat::test_that(
      desc = paste(text, "writes the notes as a Word comment"),
      code = {
        edits <- do.call(
          what = rbind,
          args = .WordRead(docx = docx, changes = "all")$edits
        )
        testthat::expect_equal(object = edits$type, expected = "comment")
        testthat::expect_equal(object = edits$author, expected = "Ann")
        testthat::expect_equal(
          object = edits$text,
          expected = "Check \\added{this} and 50%."
        )
        testthat::expect_false(
          object = any(grepl(pattern = "Check", x = read$text, fixed = TRUE))
        )
      }
    )
    testthat::test_that(
      desc = paste(text, "stops when a table is missing"),
      code = {
        check <- .LatexWordCheck(
          text = paste(
            "\\begin{document}",
            "\\begin{tabular}\\begin{tabular}\\includegraphics"
          ),
          docx = docx,
          messages = "[WARNING] Citeproc: citation K1 not found"
        )
        testthat::expect_length(object = check$problems, n = 2L)
        testthat::expect_match(
          object = check$problems[1],
          regexp = "tables: 2 in the LaTeX document, 1 in the Word copy"
        )
      }
    )
    unlink(x = root, recursive = TRUE)
  },
  text = "test-rProject-latex-word"
)
