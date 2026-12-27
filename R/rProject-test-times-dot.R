.TestTimes <- function(file,
                       results = NULL) {
  # the seconds each test file took in the last run: read them, or (with
  # results) write them, keeping the times of the files that did not run
  times <- numeric(length = 0)
  if (file.exists(file)) {
    old <- utils::read.delim(file = file, stringsAsFactors = FALSE)
    times <- stats::setNames(
      object = as.numeric(x = old$seconds),
      nm = old$file
    )
  }
  if (!is.null(x = results) && nrow(x = results) > 0L) {
    new <- tapply(X = results$real, INDEX = results$file, FUN = sum)
    names(x = new) <- sub(
      pattern = "\\.[rR]$",
      replacement = "",
      x = sub(pattern = "^test[-_]", replacement = "", x = names(x = new))
    )
    times[names(x = new)] <- round(x = as.numeric(x = new), digits = 2)
    times <- times[order(names(x = times))]
    dir.create(
      path = dirname(path = file),
      showWarnings = FALSE,
      recursive = TRUE
    )
    utils::write.table(
      x = data.frame(file = names(x = times), seconds = unname(obj = times)),
      file = file,
      sep = "\t",
      quote = FALSE,
      row.names = FALSE
    )
  }
  times
}
