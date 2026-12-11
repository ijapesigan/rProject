.ShareStem <- function(file) {
  # the document stem from <stem>, <stem>.Rtex, or <stem>.tex
  stem <- sub(
    pattern = "\\.(Rtex|tex)$",
    replacement = "",
    x = basename(path = file)
  )
  if (length(x = stem) != 1L || !nzchar(x = stem)) {
    stop("\n\nName one document: FILE=<stem>.\n\n", call. = FALSE)
  }
  stem
}
