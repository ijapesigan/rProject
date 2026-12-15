.LibFold <- function(x) {
  # text reduced to lower-case letters and digits, to compare titles:
  # LaTeX commands, braces, accents, spaces, and punctuation are dropped
  x <- iconv(x = enc2utf8(x = x), from = "UTF-8", to = "UTF-8", sub = "")
  # ligatures that pdftotext returns
  x <- gsub(pattern = "\ufb01", replacement = "fi", x = x, fixed = TRUE)
  x <- gsub(pattern = "\ufb02", replacement = "fl", x = x, fixed = TRUE)
  x <- .LibLatex(x = x, escape = FALSE)
  x <- gsub(pattern = "\\\\[A-Za-z]+", replacement = "", x = x)
  tolower(x = gsub(pattern = "[^A-Za-z0-9]", replacement = "", x = x))
}
