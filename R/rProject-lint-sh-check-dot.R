.LintShCheck <- function(path) {
  # shellcheck, when the image has it (guide 007); CI runs it either way.
  # The same files as CI (`.LintShFiles()`), one file per call: in one call
  # for every file, shellcheck 0.11.0 reports SC2031 for a variable that
  # another file sets in a subshell, and CI checks each file on its own.
  # A finding is an error (`Lint()` stops, as the public run fails on any
  # finding) unless `LINTR_ERROR_ON_LINT=false`.
  shellcheck <- Sys.which(names = "shellcheck")
  files <- .LintShFiles(path = path)
  if (length(x = files) == 0L) {
    .LintBind(rows = list())
  } else if (!nzchar(x = shellcheck)) {
    message("sh-check: no shellcheck in this image; CI will run it")
    .LintBind(rows = list())
  } else {
    off <- identical(
      x = tolower(x = Sys.getenv(x = "LINTR_ERROR_ON_LINT", unset = "true")),
      y = "false"
    )
    # each finding has its file, line, column, level, and message
    pattern <- "^(.*):([0-9]+):[0-9]+: [a-z]+: (.*)$"
    rows <- lapply(
      X = files,
      FUN = function(file) {
        out <- suppressWarnings(
          expr = system2(
            command = shellcheck,
            args = c(
              "--format=gcc",
              "--severity=style",
              shQuote(string = file.path(path, file))
            ),
            stdout = TRUE,
            stderr = FALSE
          )
        )
        out <- out[grepl(pattern = pattern, x = out)]
        .LintRow(
          file = rep_len(x = file, length.out = length(x = out)),
          line = as.integer(
            x = sub(pattern = pattern, replacement = "\\2", x = out)
          ),
          rule = "sh-check",
          message = sub(pattern = pattern, replacement = "\\3", x = out),
          level = ifelse(test = off, yes = "warning", no = "error")
        )
      }
    )
    .LintBind(rows = rows)
  }
}
