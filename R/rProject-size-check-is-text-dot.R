.SizeCheckIsText <- function(file) {
  binary <- c(
    "pdf", "epub", "png", "jpg", "jpeg", "gif", "tif", "tiff", "bmp", "ico",
    "webp", "eps", "ps", "svgz", "rds", "rda", "rdata", "xz", "gz", "bz2",
    "zip", "tar", "7z", "sif", "docx", "xlsx", "pptx", "odt", "ttf", "otf",
    "woff", "woff2", "so", "o", "dll"
  )
  extension <- tolower(x = tools::file_ext(x = file))
  if (extension %in% binary) {
    FALSE
  } else {
    con <- file(
      description = file,
      open = "rb"
    )
    head_bytes <- readBin(
      con = con,
      what = "raw",
      n = 8000
    )
    close(con = con)
    length(x = head_bytes) > 0L && !any(head_bytes == as.raw(x = 0))
  }
}
