.LatexCleanStale <- function(path,
                             written) {
  # the folders and zips in .setup/latex/clean/ that this run did not
  # write and that are older than their source (or have none), by name.
  # Nothing is deleted. The -incoming and -word folders hold the
  # co-authors' files and are not looked at
  latex <- file.path(path, ".setup", "latex")
  clean <- file.path(latex, "clean")
  entries <- list.files(path = clean, no.. = TRUE)
  stems <- sub(pattern = "\\.zip$", replacement = "", x = entries)
  look <- !(stems %in% written) &
    !grepl(pattern = "-(incoming|word)$", x = stems)
  stale <- vapply(
    X = which(x = look),
    FUN = function(i) {
      source <- file.path(latex, paste0(stems[i], c(".Rtex", ".tex")))
      source <- source[file.exists(source)]
      length(x = source) == 0 ||
        as.numeric(x = file.mtime(file.path(clean, entries[i]))) <
          max(as.numeric(x = file.mtime(source)))
    },
    FUN.VALUE = logical(length = 1L)
  )
  entries[which(x = look)[stale]]
}
