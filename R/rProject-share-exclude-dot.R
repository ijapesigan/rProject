.ShareExclude <- function(stem) {
  # the git pathspecs that leave out what Share() writes for reading only:
  # the PDFs (<stem>/pdf/) and the Word copy (<stem>/word/) are not edits
  # to port
  .ShellQuote(x = paste0(":(exclude)", stem, c("/pdf", "/word")))
}
