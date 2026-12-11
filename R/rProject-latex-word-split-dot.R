.LatexWordSplit <- function(x) {
  # the items of an apa7 list: split at the commas outside braces, and drop
  # the braces around an item ("1, {1, 3}" gives "1" and "1, 3")
  chars <- strsplit(x = x, split = "")[[1]]
  depth <- cumsum(x = (chars == "{") - (chars == "}"))
  item <- cumsum(x = chars == "," & depth == 0L)
  chars[chars == "," & depth == 0L] <- ""
  out <- vapply(
    X = split(x = chars, f = item),
    FUN = paste,
    FUN.VALUE = character(length = 1L),
    collapse = ""
  )
  out <- trimws(x = unname(obj = out))
  sub(pattern = "^\\{(.*)\\}$", replacement = "\\1", x = out)
}
