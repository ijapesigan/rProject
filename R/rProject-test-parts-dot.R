.TestParts <- function(files,
                       times,
                       parts = 4L) {
  # the slowest file first, each to the part with the least time so far;
  # a file without a time gets the median (1 second when nothing is known)
  parts <- max(1L, min(as.integer(x = parts), length(x = files)))
  seconds <- times[files]
  unknown <- stats::median(x = seconds, na.rm = TRUE)
  if (is.na(x = unknown)) {
    unknown <- 1
  }
  seconds[is.na(x = seconds)] <- unknown
  names(x = seconds) <- files
  groups <- rep(x = list(character(length = 0)), times = parts)
  load <- numeric(length = parts)
  for (file in files[order(-seconds, files)]) {
    i <- which.min(x = load)
    groups[[i]] <- c(groups[[i]], file)
    load[i] <- load[i] + seconds[[file]]
  }
  groups
}
