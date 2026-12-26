.StyleLocked <- function(path) {
  # the .R files that make style leaves as they are: the copies of another
  # library's functions in .setup/r-dependencies/<lib>/ and the locked
  # copies of them elsewhere (.LintLocked(): R/, written by Dependencies()).
  # They stay identical, byte for byte, to the files of the parent library,
  # where they are styled; relative to path
  files <- .LintList(
    path = path,
    pattern = "\\.[Rr]$"
  )
  sort(
    x = files[
      grepl(pattern = "^\\.setup/r-dependencies/", x = files) |
        .LintLocked(path = path, files = files)
    ]
  )
}
