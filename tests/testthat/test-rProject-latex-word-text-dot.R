## ---- test-rProject-latex-word-text-dot
lapply(
  X = 1,
  FUN = function(i,
                 text) {
    labels <- c("tab:a" = "1", "fig:a" = "2", "eq:a" = "3", "eq:b" = "4")
    source <- paste(
      c(
        "\\documentclass{apa7}",
        "\\title{T}",
        "\\authorsnames[1, {1, 2}]{Ann Lee, Bo Kim}",
        "\\authorsaffiliations{{Dept, A}, {Dept, B}}",
        "\\abstract{Short.}",
        "\\keywords{k1; k2}",
        "\\authornote{\\addORCIDlink{Ann Lee}{0000-1}.}",
        "\\begin{document}",
        "\\begin{picture}(0,0)\\put(0,0){logo}\\end{picture}",
        "\\maketitle",
        "See Table~\\ref{tab:a}, \\eqref{eq:a}, and \\ref{no}.",
        "\\begin{align}",
        "a &= \\begin{cases} 1 \\\\ 2 \\end{cases} \\label{eq:a} \\\\",
        "b &= 2 \\label{eq:b}",
        "\\end{align}",
        "\\begin{table*}[htbp]",
        "\\centering",
        "\\caption{Table Title}\\label{tab:a}",
        "\\begin{tabular}{l}x\\end{tabular}",
        "\\end{table*}",
        "\\begin{figure}",
        "\\includegraphics{f.pdf}",
        "\\caption{Figure Title}",
        "\\label{fig:a}",
        "\\figurenote{The note.}",
        "\\end{figure}",
        "\\printbibliography",
        "\\end{document}"
      ),
      collapse = "\n"
    )
    out <- .LatexWordText(text = source, labels = labels)
    has <- function(pattern) {
      grepl(pattern = pattern, x = out, fixed = TRUE)
    }
    testthat::test_that(
      desc = paste(text, "writes the title page"),
      code = {
        testthat::expect_true(
          object = has(pattern = "Ann Lee\\textsuperscript{1}, Bo Kim")
        )
        testthat::expect_true(
          object = has(pattern = "\\textsuperscript{2}Dept, B")
        )
        testthat::expect_true(
          object = has(pattern = "\\section*{Abstract}\n\nShort.")
        )
        testthat::expect_true(object = has(pattern = "Keywords:} k1; k2"))
        testthat::expect_true(
          object = has(pattern = "https://orcid.org/0000-1")
        )
        testthat::expect_false(object = has(pattern = "\\maketitle"))
        testthat::expect_false(object = has(pattern = "logo"))
      }
    )
    testthat::test_that(
      desc = paste(text, "writes the numbers, and reports a missing one"),
      code = {
        testthat::expect_true(object = has(pattern = "Table~1, (3), and ??."))
        testthat::expect_equal(
          object = attr(x = out, which = "missing"),
          expected = "no"
        )
        testthat::expect_true(
          object = has(pattern = "\\end{cases}  \\qquad (3)\n\\\\\nb")
        )
        testthat::expect_true(
          object = has(pattern = "b &= 2  \\qquad (4)\n\\end{align}")
        )
      }
    )
    testthat::test_that(
      desc = paste(text, "writes the titles and notes of tables and figures"),
      code = {
        testthat::expect_true(
          object = has(pattern = "\\textbf{Table 1}\n\n\\textit{Table Title}")
        )
        testthat::expect_true(
          object = has(pattern = "\\textbf{Figure 2}\n\n\\textit{Figure Title}")
        )
        testthat::expect_true(
          object = has(pattern = "\\textit{Note.} The note.")
        )
        testthat::expect_false(object = has(pattern = "\\begin{table"))
        testthat::expect_false(object = has(pattern = "\\label"))
        testthat::expect_true(object = has(pattern = "WORDREFERENCES"))
      }
    )
    testthat::test_that(
      desc = paste(text, "sets an apa7 document in manuscript mode"),
      code = {
        testthat::expect_equal(
          object = .LatexWordMode(
            text = "\\documentclass[jou, 10pt]{apa7}\\usepackage[x]{y}"
          ),
          expected = "\\documentclass[man, 10pt]{apa7}\\usepackage[x]{y}"
        )
        testthat::expect_equal(
          object = .LatexWordMode(text = "\\documentclass[jou]{article}"),
          expected = "\\documentclass[jou]{article}"
        )
      }
    )
    testthat::test_that(
      desc = paste(text, "works without a title page"),
      code = {
        plain <- .LatexWordText(
          text = "\\begin{document}\nHi.\n\\end{document}",
          labels = character(length = 0L)
        )
        testthat::expect_true(
          object = grepl(pattern = "Hi.", x = plain, fixed = TRUE)
        )
      }
    )
  },
  text = "test-rProject-latex-word-text-dot"
)
