.LatexWordCheck <- function(text,
                            docx,
                            messages) {
  # compare the Word file with the LaTeX text: `problems` (a table, a figure,
  # or a citation is missing) and `notes` (parts to look at in the PDF)
  folder <- tempfile(pattern = "docx")
  utils::unzip(
    zipfile = docx,
    files = "word/document.xml",
    exdir = folder
  )
  xml <- paste(
    readLines(
      con = file.path(folder, "word", "document.xml"),
      warn = FALSE,
      encoding = "UTF-8"
    ),
    collapse = "\n"
  )
  unlink(x = folder, recursive = TRUE)
  count <- function(pattern,
                    x) {
    lengths(x = regmatches(x = x, m = gregexpr(pattern = pattern, text = x)))
  }
  body <- sub(
    pattern = "^.*\\\\begin\\{document\\}",
    replacement = "",
    x = text
  )
  expected <- c(
    tables = count(
      pattern = "\\\\begin\\{(tabular[x*]?|longtable|tabulary)\\}",
      x = body
    ),
    figures = count(pattern = "\\\\includegraphics", x = body)
  )
  found <- c(
    tables = count(pattern = "<w:tbl>", x = xml),
    figures = count(pattern = "<w:drawing>", x = xml)
  )
  citation <- grep(
    pattern = "[Cc]itation .* not found|[Cc]iteproc: citation",
    x = messages,
    value = TRUE
  )
  lost <- names(x = expected)[found < expected]
  list(
    problems = c(
      sprintf(
        fmt = "%s: %d in the LaTeX document, %d in the Word copy",
        lost,
        expected[lost],
        found[lost]
      ),
      citation
    ),
    notes = c(
      setdiff(x = messages[nzchar(x = messages)], y = citation),
      paste(
        "cross-reference without a number:",
        attr(x = text, which = "missing")
      )[seq_along(along.with = attr(x = text, which = "missing"))]
    ),
    counts = c(
      found,
      equations = count(pattern = "<m:oMath>", x = xml)
    )
  )
}
