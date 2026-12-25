.VerifyPdfSame <- function(local,
                           private) {
  # a PDF drawn again differs in its creation date, modification date,
  # and ID only: not a change
  pdf <- all(tolower(x = tools::file_ext(x = c(local, private))) == "pdf")
  if (pdf) {
    patterns <- c(
      "/(CreationDate|ModDate) ?\\([^)]*\\)",
      "/ID ?\\[ ?<[0-9A-Fa-f]*> ?<[0-9A-Fa-f]*> ?\\]",
      "<xmp:(CreateDate|ModifyDate|MetadataDate)>[^<]*</xmp:[A-Za-z]+>"
    )
    body <- function(file) {
      bytes <- readBin(con = file, what = "raw", n = file.size(file))
      # rawToChar() stops on a nul byte
      bytes[bytes == as.raw(x = 0L)] <- as.raw(x = 1L)
      text <- rawToChar(x = bytes)
      for (pattern in patterns) {
        text <- gsub(
          pattern = pattern,
          replacement = "",
          x = text,
          perl = TRUE,
          useBytes = TRUE
        )
      }
      text
    }
    identical(x = body(file = local), y = body(file = private))
  } else {
    FALSE
  }
}
