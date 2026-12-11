.LatexWordTikz <- function(text,
                           folder) {
  # pandoc cannot draw TikZ: typeset the pictures of the document, one per
  # page (the preview package), with the preamble but without the text, since
  # the title page of a class can fail there, and use a PNG of each. When
  # that fails, the text says that the figure is in the PDF, and the
  # attribute `lost` counts the pictures
  pattern <- "(?s)\\\\begin\\{tikzpicture\\}.*?\\\\end\\{tikzpicture\\}"
  start <- regexpr(pattern = "\\begin{document}", text = text, fixed = TRUE)
  before <- substr(x = text, start = 1L, stop = start - 1L)
  body <- substring(text = text, first = start)
  matches <- gregexpr(pattern = pattern, text = body, perl = TRUE)
  pictures <- regmatches(x = body, m = matches)[[1]]
  n <- length(x = pictures)
  lost <- 0L
  if (start != -1L && n > 0L) {
    tex <- file.path(folder, "wordtikz.tex")
    writeLines(
      text = enc2utf8(
        x = paste0(
          before,
          "\\usepackage[active,tightpage]{preview}\n",
          "\\PreviewEnvironment{tikzpicture}\n",
          "\\setlength{\\PreviewBorder}{4pt}\n",
          "\\begin{document}\n",
          paste(pictures, collapse = "\n\n"),
          "\n\\end{document}\n"
        )
      ),
      con = tex,
      useBytes = TRUE
    )
    .LatexCleanCompile(tex = tex)
    pdf <- file.path(folder, "wordtikz.pdf")
    if (file.exists(pdf) && nzchar(x = Sys.which(names = "pdftoppm"))) {
      system2(
        command = "pdftoppm",
        args = c(
          "-png", "-r", "300",
          .ShellQuote(x = c(pdf, file.path(folder, "wordtikz")))
        )
      )
    }
    png <- sort(
      x = list.files(path = folder, pattern = "^wordtikz-[0-9]+\\.png$")
    )
    if (length(x = png) == n) {
      new <- paste0("\\includegraphics{", png, "}")
    } else {
      lost <- n
      new <- rep(x = "\\textbf{[This figure is in the PDF.]}", times = n)
    }
    regmatches(x = body, m = matches) <- list(new)
    text <- paste0(before, body)
  }
  attr(x = text, which = "lost") <- lost
  text
}
