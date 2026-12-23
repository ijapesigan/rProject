.TestSummary <- function(outputs,
                         seconds,
                         files) {
  # the results of the parts in one data frame, with the summary line and
  # the problems (failed tests, parts that did not finish) as attributes
  columns <- c(
    "file", "test", "nb", "passed", "failed", "skipped", "error", "warning",
    "real"
  )
  done <- file.exists(outputs)
  results <- do.call(
    what = "rbind",
    args = lapply(
      X = outputs[done],
      FUN = function(output) {
        readRDS(file = output)[, columns, drop = FALSE]
      }
    )
  )
  if (is.null(x = results)) {
    results <- data.frame(
      file = character(length = 0),
      test = character(length = 0),
      nb = integer(length = 0),
      passed = integer(length = 0),
      failed = integer(length = 0),
      skipped = logical(length = 0),
      error = logical(length = 0),
      warning = integer(length = 0),
      real = numeric(length = 0)
    )
  }
  bad <- results$failed > 0L | results$error
  fail <- sum(results$failed) + sum(results$error)
  skip <- sum(results$skipped)
  problems <- c(
    paste0(results$file[bad], ": ", results$test[bad])[
      seq_len(length.out = sum(bad))
    ],
    vapply(
      X = which(x = !done),
      FUN = function(i) {
        log <- sub(pattern = "\\.Rds$", replacement = ".log", x = outputs[i])
        lines <- character(length = 0)
        if (file.exists(log)) {
          lines <- utils::tail(x = readLines(con = log, warn = FALSE), n = 3L)
        }
        paste0(
          "part ",
          i,
          " did not finish: ",
          paste0(lines, collapse = " / ")
        )
      },
      FUN.VALUE = character(length = 1)
    )
  )
  attr(x = results, which = "problems") <- problems
  attr(x = results, which = "summary") <- paste0(
    "Test(): ",
    length(x = outputs),
    " parts, ",
    files,
    " files, ",
    round(x = seconds),
    " s: [ FAIL ",
    fail,
    " | WARN ",
    sum(results$warning),
    " | SKIP ",
    skip,
    " | PASS ",
    sum(results$passed),
    " ]"
  )
  results
}
