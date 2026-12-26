.LintMdStrip <- function(lines,
                         display = TRUE) {
  # blank fenced code, inline code, the YAML header, and (display) the
  # lines of a $$ ... $$ block, from a line that is $$ to the next; line
  # numbers hold
  inside <- FALSE
  for (i in seq_along(along.with = lines)) {
    fence <- grepl(pattern = "^\\s*```", x = lines[i])
    if (inside || fence) {
      lines[i] <- ""
    }
    if (fence) {
      inside <- !inside
    }
  }
  if (length(x = lines) > 0L && lines[1] == "---") {
    end <- which(x = lines == "---")
    if (length(x = end) > 1L) {
      lines[seq_len(length.out = end[2])] <- ""
    }
  }
  if (display) {
    inside <- FALSE
    for (i in seq_along(along.with = lines)) {
      mark <- grepl(pattern = "^\\s*\\$\\$\\s*$", x = lines[i])
      if (inside || mark) {
        lines[i] <- ""
      }
      if (mark) {
        inside <- !inside
      }
    }
  }
  gsub(pattern = "`[^`]*`", replacement = "", x = lines)
}
