.LibInboxRecord <- function(file,
                            doi,
                            text,
                            library,
                            root,
                            preprint = FALSE,
                            other = character(length = 0)) {
  # the row of a file (or a .bib or .ris record) with a DOI: a match in the
  # library by DOI, else a draft of the new entry from its record
  identifier <- paste0("doi:", doi)
  known <- if (nrow(x = library) > 0L) {
    which(x = tolower(x = library$doi) == tolower(x = doi))
  } else {
    integer(length = 0)
  }
  if (length(x = known) > 0L) {
    .LibInboxMatch(
      file = file,
      identifier = identifier,
      entry = library[known[1], ],
      root = root
    )
  } else {
    record <- if (preprint) {
      .LibDatacite(doi = doi)
    } else {
      .LibCrossref(doi = doi)
    }
    if (is.null(x = record)) {
      .LibInboxRow(
        file = basename(path = file),
        action = "ask: no record for the DOI",
        identifier = identifier
      )
    } else {
      entry <- .LibEntry(record = record, library = library)
      # the DOI may be that of a cited work: its title must be in the text
      full_title <- unlist(x = record$title)[1]
      title <- .LibFold(
        x = sub(pattern = "<.*$|:.*$", replacement = "", x = full_title)
      )
      elsewhere <- nzchar(x = text) && nzchar(x = title) &&
        !grepl(pattern = title, x = .LibFold(x = text), fixed = TRUE)
      taken <- nrow(x = library) > 0L && any(
        grepl(pattern = paste0("^", entry$key, "[a-z]?$"), x = library$key)
      )
      action <- if (preprint) {
        "ask: preprint, check for a published version"
      } else if (elsewhere) {
        "ask: the DOI's title is not in the first pages"
      } else if (taken) {
        "ask: the key is taken, choose a suffix"
      } else {
        "new"
      }
      .LibInboxRow(
        file = basename(path = file),
        action = action,
        identifier = identifier,
        repository = entry$repo,
        key = entry$key,
        questions = c(
          if (length(x = other) > 0L) {
            paste(
              "other DOIs in the first pages:",
              paste(other, collapse = " ")
            )
          },
          entry$questions
        )
      )
    }
  }
}
