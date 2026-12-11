.UploadMessage <- function(lines,
                           fixup) {
  # the whole commit message block of the change set (the first block) or
  # of the newest fix-up (the first block after its heading), without the
  # leading and trailing empty lines
  fences <- which(x = grepl(pattern = "^```", x = lines))
  pairs <- seq_len(length.out = length(x = fences) %/% 2L)
  opens <- fences[2L * pairs - 1L]
  closes <- fences[2L * pairs]
  if (fixup) {
    heading <- which(x = grepl(pattern = "^## Fix-up", x = lines))
    keep <- opens > max(c(heading, 0L)) & length(x = heading) > 0L
    opens <- opens[keep]
    closes <- closes[keep]
  }
  message <- character(length = 0)
  if (length(x = opens) > 0L && closes[1] > opens[1] + 1L) {
    message <- lines[seq(from = opens[1] + 1L, to = closes[1] - 1L)]
    full <- which(x = nzchar(x = trimws(x = message)))
    if (length(x = full) > 0L) {
      message <- message[seq(from = min(full), to = max(full))]
    } else {
      message <- character(length = 0)
    }
  }
  message
}
