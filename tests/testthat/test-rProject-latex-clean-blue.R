## ---- test-rProject-latex-clean-blue
lapply(
  X = 1,
  FUN = function(i,
                 text) {
    testthat::skip_on_cran()
    testthat::test_that(
      desc = paste(text, "the black text drops the lines and the macro"),
      code = {
        testthat::expect_equal(
          object = .LatexCleanBlack(
            text = paste0(
              .LatexCleanBlue(),
              "\\begin{document}a \\new{b {c}\n\nd}, \\newpage"
            )
          ),
          expected = "\\begin{document}a b {c}\n\nd, \\newpage"
        )
        testthat::expect_equal(
          object = .LatexCleanBlack(text = "a \\new{b}"),
          expected = "a \\new{b}"
        )
      }
    )
    testthat::test_that(
      desc = paste(text, "compiles in each place of a document (slow)"),
      code = {
        .SkipSlow()
        testthat::skip_if(
          condition = Sys.which(names = "latexmk") == "",
          message = "latexmk not found"
        )
        root <- tempfile(pattern = "blue")
        dir.create(path = root)
        on.exit(expr = unlink(x = root, recursive = TRUE), add = TRUE)
        tex <- file.path(root, "a.tex")
        source <- paste(
          c(
            "\\documentclass{article}",
            "\\usepackage[table]{xcolor}",
            "\\usepackage{amsmath, changes, hyperref}",
            "\\title{A \\added{title}}",
            "\\begin{document}",
            "\\maketitle",
            "\\tableofcontents",
            "\\section{One \\added{more \\emph{heading}}}",
            "\\added{First paragraph.",
            "",
            "Second paragraph, $\\boldsymbol{\\beta}$.}",
            "\\begin{table}\\caption{A \\replaced{new}{old} caption}",
            "\\begin{tabular}{ll}a & \\added{b} \\\\ \\end{tabular}",
            "\\end{table}",
            "\\begin{equation}y \\added{= x^{2}} + \\replaced{z}{w}",
            "\\end{equation}",
            # a space at the start of the text stays
            "\\setbox0=\\hbox{a\\added{ b}}\\setbox2=\\hbox{a b}",
            "\\ifdim\\wd0=\\wd2\\else\\errmessage{space lost}\\fi",
            "\\begin{itemize}\\item \\added{An item}\\end{itemize}",
            "\\end{document}"
          ),
          collapse = "\n"
        )
        writeLines(
          text = .LatexCleanText(text = source, view = "clean"),
          con = tex
        )
        testthat::expect_length(
          object = .LatexCleanCompile(tex = tex),
          n = 0L
        )
        # the heading reaches the PDF bookmarks as text
        testthat::expect_false(
          object = any(
            grepl(
              pattern = "Token not allowed in a PDF string",
              x = readLines(con = file.path(root, "a.log"), warn = FALSE)
            )
          )
        )
      }
    )
  },
  text = "test-rProject-latex-clean-blue"
)
