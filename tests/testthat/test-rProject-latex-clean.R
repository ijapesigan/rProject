## ---- test-rProject-latex-clean
lapply(
  X = 1,
  FUN = function(i,
                 text) {
    testthat::test_that(
      desc = paste(text, "writes a clean copy that compiles on its own (slow)"),
      code = {
        .SkipSlow()
        testthat::skip_if(
          condition = Sys.which(names = "latexmk") == "",
          message = "latexmk not found"
        )
        root <- .TestProject(pattern = "latex clean project ")
        latex <- file.path(root, ".setup", "latex")
        dir.create(path = file.path(latex, "bib"), recursive = TRUE)
        dir.create(path = file.path(latex, "figures", "pdf"), recursive = TRUE)
        grDevices::pdf(file = file.path(latex, "figures", "pdf", "plot.pdf"))
        graphics::plot(x = 1)
        grDevices::dev.off()
        writeLines(
          text = paste0(
            "@article{",
            c("Cited-2020", "Deleted-2021", "Unused-2022"),
            ", author = {A}, title = {T}, journal = {J}, year = {2020}}"
          ),
          con = file.path(latex, "bib", "bib.bib")
        )
        writeLines(
          text = c(
            "\\documentclass{article}",
            "\\usepackage{graphicx}",
            "\\usepackage{todonotes, changes}",
            "\\usepackage[backend=biber]{biblatex}",
            paste0(
              "\\addbibresource{",
              file.path(latex, "bib", "bib.bib"),
              "}"
            ),
            "\\begin{document}",
            "% a private note",
            paste0(
              "Text \\added{added \\parencite{Cited-2020}}",
              "\\deleted{gone \\parencite{Deleted-2021}}."
            ),
            "\\todo[inline]{a note}",
            "\\includegraphics[width=1in]{figures/pdf/plot.pdf}",
            "\\printbibliography",
            "\\end{document}"
          ),
          con = file.path(latex, "testProject-paper.tex")
        )
        writeLines(
          text = c(
            "\\documentclass{article}",
            "\\usepackage[letter]{.setup/latex/sty/rproject-revision}",
            "\\makeatletter",
            "\\@namedef{revpage@key}{3}",
            "\\makeatother",
            "\\begin{document}", "See \\pp{key}.", "\\end{document}"
          ),
          con = file.path(latex, "testProject-letter.tex")
        )
        writeLines(
          text = c(
            "\\documentclass{article}",
            "\\begin{document}", "Plain.", "\\end{document}"
          ),
          con = file.path(latex, "testProject-plain.tex")
        )
        dir.create(path = file.path(root, "detritus", "tex"), recursive = TRUE)
        # a copy of an earlier run, older than its source
        stale <- file.path(latex, "clean", "testProject-plain")
        dir.create(path = stale, recursive = TRUE)
        Sys.setFileTime(path = stale, time = Sys.time() - 3600)
        said <- testthat::capture_messages(code = LatexClean(path = root))
        testthat::expect_true(
          object = any(
            grepl(
              pattern = "skipped \\(no tracked changes\\): testProject-plain",
              x = said
            )
          )
        )
        testthat::expect_true(
          object = any(
            grepl(pattern = "stale .*: testProject-plain", x = said)
          )
        )
        testthat::expect_true(object = dir.exists(paths = stale))
        folder <- file.path(latex, "clean", "testProject-paper")
        testthat::expect_true(
          object = all(
            file.exists(
              file.path(
                folder,
                c(
                  "testProject-paper.tex", "testProject-paper.pdf",
                  "testProject-paper.bbl", "testProject-paper-tracked.pdf",
                  "bib.bib", "figures/plot.pdf"
                )
              )
            )
          )
        )
        clean <- file.path(latex, "clean")
        testthat::expect_true(
          object = file.exists(file.path(clean, "testProject-paper.zip"))
        )
        # the letter: after the paper, with its page, without a tracked PDF
        letter <- file.path(clean, "testProject-letter")
        testthat::expect_true(
          object = file.exists(file.path(letter, "testProject-letter.pdf"))
        )
        testthat::expect_false(
          object = file.exists(
            file.path(letter, "testProject-letter-tracked.pdf")
          )
        )
        testthat::expect_true(
          object = any(
            grepl(
              pattern = "See p.~3.",
              x = readLines(con = file.path(letter, "testProject-letter.tex")),
              fixed = TRUE
            )
          )
        )
        tex <- readLines(con = file.path(folder, "testProject-paper.tex"))
        # the notes and the deletion are gone; changes and todonotes are
        # loaded again, for the co-authors' markup
        testthat::expect_false(
          object = any(grepl(pattern = "a (private )?note|gone", x = tex))
        )
        testthat::expect_true(object = "\\usepackage{changes}" %in% tex)
        testthat::expect_true(
          object = any(
            grepl(
              pattern = "Text \\new{added \\parencite{Cited-2020}}.",
              x = tex,
              fixed = TRUE
            )
          )
        )
        # both views' citations, nothing else
        bib <- paste(
          readLines(con = file.path(folder, "bib.bib")),
          collapse = "\n"
        )
        testthat::expect_true(object = grepl(pattern = "Cited-2020", x = bib))
        testthat::expect_true(object = grepl(pattern = "Deleted-2021", x = bib))
        testthat::expect_false(object = grepl(pattern = "Unused-2022", x = bib))
        testthat::expect_equal(
          object = readLines(con = file.path(latex, "clean", ".gitignore")),
          expected = c("*", "*/")
        )
        # nothing of the private folder is in the public export
        testthat::expect_false(
          object = any(
            startsWith(
              x = .PublicExport(root = root),
              prefix = ".setup/latex/clean/"
            )
          )
        )
        testthat::expect_error(
          object = LatexClean(path = root, file = "absent"),
          regexp = "no absent"
        )
        # a key without a page ("??") stops
        writeLines(
          text = c(
            "\\documentclass{article}",
            "\\usepackage[letter]{.setup/latex/sty/rproject-revision}",
            "\\begin{document}", "See \\pp{none}.", "\\end{document}"
          ),
          con = file.path(latex, "testProject-letter.tex")
        )
        testthat::expect_error(
          object = suppressMessages(expr = LatexClean(path = root)),
          regexp = "testProject-letter: no page .* for: none"
        )
        unlink(x = dirname(path = root), recursive = TRUE)
      }
    )
  },
  text = "test-rProject-latex-clean"
)
