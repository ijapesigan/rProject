.StyleArgLines <- function(path) {
  # one argument per line in the .R files .LintRCode() reads: line breaks
  # after "(", after commas, and before ")"; styler then sets the indent.
  # A line with a tab or a non-ASCII character is left as is (the parse
  # data count its columns differently); the lint still reports it.
  files <- .LintList(
    path = path,
    pattern = "\\.[Rr]$"
  )
  files <- setdiff(
    x = files,
    y = c(
      file.path("R", "RcppExports.R"),
      file.path("tests", "testthat.R"),
      # locked copies of another library stay as the library has them
      .StyleLocked(path = path)
    )
  )
  changed <- vapply(
    X = files,
    FUN = function(file) {
      full <- file.path(path, file)
      lines <- readLines(
        con = full,
        warn = FALSE
      )
      fixed <- .StyleArgLinesFix(lines = lines)
      if (identical(x = fixed, y = lines)) {
        FALSE
      } else {
        writeLines(
          text = fixed,
          con = full
        )
        TRUE
      }
    },
    FUN.VALUE = logical(length = 1)
  )
  invisible(x = files[changed])
}
