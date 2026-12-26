.ConformCslWrite <- function(path,
                             file) {
  # rewrites the `csl:` line of one file to the local apa.csl, when it is
  # the URL of the APA style; TRUE when the file changed
  target <- file.path(path, file)
  lines <- readLines(con = target, warn = FALSE)
  at <- grep(
    pattern = "^csl:\\s*[\"']?https?://.*/apa\\.csl[\"']?\\s*$",
    x = lines
  )
  local <- .ConformCslLocal(file = file)
  done <- length(x = at) > 0L && !is.na(x = local)
  if (done) {
    lines[at] <- paste("csl:", local)
    writeLines(text = lines, con = target)
  }
  done
}
