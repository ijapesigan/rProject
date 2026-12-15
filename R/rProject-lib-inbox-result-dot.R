.LibInboxResult <- function(row,
                            status,
                            key = row$key,
                            questions = "") {
  # one row of what LibInboxFile() did
  data.frame(
    file = row$file,
    repository = row$repository,
    key = key,
    status = status,
    questions = paste(questions, collapse = "; "),
    stringsAsFactors = FALSE
  )
}
