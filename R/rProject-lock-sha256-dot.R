.LockSha256 <- function(file) {
  # tools::sha256sum() (R 4.5.0) needs no program: on Windows, sha256sum
  # writes a backslash before the sum of a path that has one. An older R
  # runs the program, and the backslash is removed.
  native <- get0(
    x = "sha256sum",
    envir = asNamespace(ns = "tools"),
    mode = "function",
    inherits = FALSE
  )
  if (is.null(x = native)) {
    out <- suppressWarnings(
      expr = system2(
        command = "sha256sum",
        args = shQuote(string = file),
        stdout = TRUE,
        stderr = FALSE
      )
    )
    out <- ifelse(
      test = length(x = out) == 1 &&
        is.null(x = attr(x = out, which = "status")),
      yes = sub(
        pattern = "^\\\\?([0-9a-f]+)\\s.*$",
        replacement = "\\1",
        x = out
      ),
      no = NA_character_
    )
  } else {
    out <- unname(obj = native(file))
  }
  out
}
