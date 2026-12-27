.SubmittedStale <- function(path,
                            stems) {
  # what is older than it should be, by name: a clean PDF older than the
  # document's source (.Rtex or .tex), and a zip that is missing or older
  # than the clean .tex (Share() rewrites the clean copy without the zip)
  latex <- file.path(path, ".setup", "latex")
  clean <- file.path(latex, "clean")
  time <- function(file) {
    as.numeric(x = file.mtime(file))
  }
  out <- character(length = 0L)
  for (stem in stems) {
    source <- file.path(latex, paste0(stem, c(".Rtex", ".tex")))
    source <- source[file.exists(source)]
    pdf <- file.path(clean, stem, paste0(stem, ".pdf"))
    tex <- file.path(clean, stem, paste0(stem, ".tex"))
    zip <- file.path(clean, paste0(stem, ".zip"))
    if (time(file = pdf) < max(time(file = source))) {
      out <- c(out, paste0(stem, ".pdf (older than its source)"))
    }
    if (!file.exists(zip)) {
      out <- c(out, paste0(stem, ".zip (missing)"))
    } else if (file.exists(tex) && time(file = zip) < time(file = tex)) {
      out <- c(out, paste0(stem, ".zip (older than the clean copy)"))
    }
  }
  out
}
