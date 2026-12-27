.SubmittedSame <- function(clean,
                           tracked) {
  # TRUE when the tracked PDF shows nothing the clean PDF does not (a
  # supplement or a letter without tracked changes). The bytes always
  # differ (build dates, the file name), so: the same file but for its
  # dates (.VerifyPdfSame()), or the same text (pdftotext)
  same <- .VerifyPdfSame(local = clean, private = tracked)
  pdftotext <- Sys.which(names = "pdftotext")
  if (!same && nzchar(x = pdftotext)) {
    text <- function(file) {
      suppressWarnings(
        expr = system2(
          command = unname(obj = pdftotext),
          args = c("-layout", .ShellQuote(x = file), "-"),
          stdout = TRUE,
          stderr = FALSE
        )
      )
    }
    one <- text(file = clean)
    two <- text(file = tracked)
    same <- length(x = one) > 0L && identical(x = one, y = two)
  }
  same
}
