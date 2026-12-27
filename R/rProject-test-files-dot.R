.TestFiles <- function(path,
                       filter = NULL) {
  # the names testthat filters on: without "test-" (or "test_") and ".R";
  # a file "test.R" is "test"
  files <- list.files(
    path = file.path(path, "tests", "testthat"),
    pattern = "^test.*\\.[rR]$"
  )
  files <- sub(pattern = "^test[-_]", replacement = "", x = files)
  files <- sub(pattern = "\\.[rR]$", replacement = "", x = files)
  if (!is.null(x = filter) && nzchar(x = filter)) {
    files <- grep(pattern = filter, x = files, value = TRUE)
  }
  sort(x = files)
}
