.LibNotesAll <- function(library,
                         root) {
  # the full texts of every entry (rows of .LibRead()), with their sizes
  empty <- data.frame(
    repo = character(length = 0),
    key = character(length = 0),
    path = character(length = 0),
    size = numeric(length = 0),
    stringsAsFactors = FALSE
  )
  rows <- lapply(
    X = seq_len(length.out = nrow(x = library)),
    FUN = function(i) {
      path <- .LibNotes(
        root = root,
        repo = library$repo[i],
        key = library$key[i]
      )
      if (length(x = path) > 0L) {
        data.frame(
          repo = library$repo[i],
          key = library$key[i],
          path = path,
          size = file.size(path),
          stringsAsFactors = FALSE
        )
      }
    }
  )
  do.call(what = rbind, args = c(list(empty), rows))
}
