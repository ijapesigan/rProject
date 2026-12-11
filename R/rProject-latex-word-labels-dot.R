.LatexWordLabels <- function(aux) {
  # the number of each \label in an .aux file (names: the labels)
  lines <- character(length = 0L)
  if (file.exists(aux)) {
    lines <- readLines(con = aux, warn = FALSE)
  }
  pattern <- "^\\\\newlabel\\{([^}]*)\\}\\{\\{(.*?)\\}\\{.*$"
  lines <- grep(pattern = pattern, x = lines, value = TRUE, perl = TRUE)
  key <- sub(pattern = pattern, replacement = "\\1", x = lines, perl = TRUE)
  value <- sub(pattern = pattern, replacement = "\\2", x = lines, perl = TRUE)
  # cleveref writes a second entry for each label
  keep <- !grepl(pattern = "@cref$", x = key)
  stats::setNames(
    object = gsub(pattern = "[{}]", replacement = "", x = value[keep]),
    nm = key[keep]
  )
}
