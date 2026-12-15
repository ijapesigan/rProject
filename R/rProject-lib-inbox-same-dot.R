.LibInboxSame <- function(file,
                          notes) {
  # the filed full text with the same bytes as an inbox file: one row
  # (repository, key, path), or none; notes = .LibNotesAll()
  same <- notes[notes$size %in% file.size(file), , drop = FALSE]
  if (nrow(x = same) > 0L) {
    same <- same[
      unname(obj = tools::md5sum(files = same$path)) %in%
        unname(obj = tools::md5sum(files = file)), ,
      drop = FALSE
    ]
  }
  utils::head(x = same, n = 1L)
}
