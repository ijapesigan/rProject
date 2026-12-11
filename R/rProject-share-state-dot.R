.ShareState <- function(path,
                        stem,
                        base = NULL) {
  # .setup/repo/share-state.tsv (stem, base): the share commit that the
  # working copy of each manuscript is in step with; with base, write it
  # (base = NA drops the row)
  file <- file.path(path, ".setup", "repo", "share-state.tsv")
  state <- data.frame(
    stem = character(length = 0),
    base = character(length = 0)
  )
  if (file.exists(file)) {
    state <- utils::read.delim(
      file = file,
      colClasses = "character"
    )
  }
  if (is.null(x = base)) {
    c(state$base[state$stem == stem], NA_character_)[1]
  } else {
    state <- state[state$stem != stem, , drop = FALSE]
    if (!is.na(x = base)) {
      state <- rbind(state, data.frame(stem = stem, base = base))
    }
    state <- state[order(state$stem), , drop = FALSE]
    dir.create(
      path = dirname(path = file),
      showWarnings = FALSE,
      recursive = TRUE
    )
    utils::write.table(
      x = state,
      file = file,
      sep = "\t",
      quote = FALSE,
      row.names = FALSE
    )
    invisible(x = base)
  }
}
