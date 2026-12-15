.LibText <- function(file) {
  # the text of the first pages of a PDF, EPUB, or DjVu file; "" when it
  # cannot be read. Inbox files come from the web: they are read as data,
  # never run, and an EPUB is not extracted
  run <- function(command, args) {
    out <- if (nzchar(x = Sys.which(names = command))) {
      suppressWarnings(
        expr = system2(
          command = command,
          args = args,
          stdout = TRUE,
          stderr = FALSE
        )
      )
    } else {
      character(length = 0)
    }
    paste(out, collapse = "\n")
  }
  path <- normalizePath(path = file)
  ext <- tolower(x = tools::file_ext(x = path))
  text <- if (ext == "pdf") {
    run(
      command = "pdftotext",
      args = c("-f", "1", "-l", "3", "-q", shQuote(string = path), "-")
    )
  } else if (ext == "djvu") {
    run(
      command = "djvutxt",
      args = c("--page=1-3", shQuote(string = path))
    )
  } else if (ext == "epub") {
    tryCatch(
      expr = {
        members <- utils::unzip(zipfile = path, list = TRUE)$Name
        opf <- members[grepl(pattern = "\\.opf$", x = members)]
        con <- unz(description = path, filename = opf[1])
        on.exit(expr = close(con = con))
        paste(readLines(con = con, warn = FALSE), collapse = "\n")
      },
      error = function(e) {
        ""
      }
    )
  } else {
    ""
  }
  # bytes that are not UTF-8 are dropped, so that regular expressions work
  iconv(x = text, from = "UTF-8", to = "UTF-8", sub = "")
}
