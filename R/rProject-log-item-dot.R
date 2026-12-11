.LogItem <- function(x) {
  # the bullets of a log's file lists: a name with a space goes in
  # backticks, which .VerifyLogFiles() reads as one name
  spaced <- grepl(pattern = " ", x = x, fixed = TRUE)
  x[spaced] <- paste0("`", x[spaced], "`")
  paste("-", x)
}
