.LibInboxRow <- function(file,
                         action,
                         identifier = "",
                         repository = "",
                         key = "",
                         questions = "") {
  # one row of the inbox table; no tabs or line breaks in a value
  clean <- function(x) {
    gsub(pattern = "[\t\r\n]+", replacement = " ", x = x)
  }
  data.frame(
    file = clean(x = file),
    identifier = clean(x = identifier),
    action = clean(x = action),
    repository = clean(x = repository),
    key = clean(x = key),
    questions = clean(x = paste(questions, collapse = "; ")),
    stringsAsFactors = FALSE
  )
}
