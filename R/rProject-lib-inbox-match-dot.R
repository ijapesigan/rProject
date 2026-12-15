.LibInboxMatch <- function(file,
                           identifier,
                           entry,
                           root,
                           questions = character(length = 0)) {
  # the row of a file whose entry is in the library (a row of .LibRead()):
  # "duplicate" when the entry already has this full text or one of its
  # kind, "full text" when it lacks one
  ext <- tolower(x = tools::file_ext(x = file))
  action <- if (ext %in% c("bib", "ris")) {
    "duplicate: the entry exists"
  } else {
    notes <- .LibNotes(root = root, repo = entry$repo, key = entry$key)
    same <- notes[file.size(notes) == file.size(file)]
    identical_bytes <- length(x = same) > 0L &&
      unname(obj = tools::md5sum(files = file)) %in%
        unname(obj = tools::md5sum(files = same))
    if (identical_bytes) {
      "duplicate: same bytes as filed"
    } else if (any(tolower(x = tools::file_ext(x = notes)) == ext)) {
      "duplicate: entry already has full text"
    } else {
      "full text"
    }
  }
  .LibInboxRow(
    file = basename(path = file),
    action = action,
    identifier = identifier,
    repository = entry$repo,
    key = entry$key,
    questions = questions
  )
}
