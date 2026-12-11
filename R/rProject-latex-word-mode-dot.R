.LatexWordMode <- function(text) {
  # an apa7 (or apa6) document in manuscript mode: the mode jou, doc, or stu
  # becomes man, since the Word copy is a manuscript and its PDF matches it
  pattern <- "\\\\documentclass\\[([^]]*)\\]\\{apa[67]\\}"
  matches <- regexpr(pattern = pattern, text = text)
  if (matches != -1L) {
    call <- regmatches(x = text, m = matches)
    options <- sub(pattern = pattern, replacement = "\\1", x = call)
    options <- trimws(
      x = strsplit(x = options, split = ",", fixed = TRUE)[[1]]
    )
    options[options %in% c("jou", "doc", "stu")] <- "man"
    regmatches(x = text, m = matches) <- sub(
      pattern = "\\[[^]]*\\]",
      replacement = paste0("[", paste(options, collapse = ", "), "]"),
      x = call
    )
  }
  text
}
