.DataTsvPaths <- function(path) {
  # the files of the data manifest (.setup/repo/data.tsv, written by
  # "rp data put"): they live in the project's private data repository as
  # release assets, so they are never listed, sent, or compared. The first
  # column, without the header; no manifest, no paths
  manifest <- file.path(path, ".setup", "repo", "data.tsv")
  out <- character(length = 0L)
  if (file.exists(manifest)) {
    lines <- readLines(con = manifest, warn = FALSE)[-1]
    out <- sub(pattern = "\t.*$", replacement = "", x = lines)
    out <- out[nzchar(x = out)]
  }
  out
}
