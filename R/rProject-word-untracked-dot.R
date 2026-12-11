.WordUntracked <- function(sent,
                           back) {
  # the paragraphs of a returned copy, with its tracked changes rejected,
  # that differ from the copy that was sent: edits made without Track
  # Changes, as a word diff ([-old-] and {+new+})
  files <- file.path(tempfile(pattern = "word"), c("sent", "back"))
  dir.create(path = dirname(path = files[1]))
  on.exit(
    expr = unlink(x = dirname(path = files[1]), recursive = TRUE),
    add = TRUE
  )
  writeLines(text = enc2utf8(x = sent), con = files[1], useBytes = TRUE)
  writeLines(text = enc2utf8(x = back), con = files[2], useBytes = TRUE)
  lines <- suppressWarnings(
    expr = system2(
      command = "git",
      args = c(
        "diff", "--no-index", "--no-color", "--word-diff=plain", "-U0",
        .ShellQuote(x = files)
      ),
      stdout = TRUE,
      stderr = FALSE
    )
  )
  header <- "^(diff --git|index |--- |\\+\\+\\+ |@@ )"
  lines <- lines[!grepl(pattern = header, x = lines)]
  Encoding(x = lines) <- "UTF-8"
  lines[nzchar(x = trimws(x = lines))]
}
