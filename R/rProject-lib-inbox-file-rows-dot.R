.LibInboxFileRows <- function(file,
                              library,
                              notes,
                              root) {
  # the rows of one inbox file
  ext <- tolower(x = tools::file_ext(x = file))
  name <- basename(path = file)
  stem <- tools::file_path_sans_ext(x = name)
  beside <- function(exts) {
    any(file.exists(file.path(dirname(path = file), paste0(stem, ".", exts))))
  }
  same <- .LibInboxSame(file = file, notes = notes)
  if (nrow(x = same) > 0L) {
    .LibInboxRow(
      file = name,
      action = "duplicate: same bytes as filed",
      repository = same$repo,
      key = same$key
    )
  } else if (ext %in% c("bib", "ris")) {
    if (beside(exts = c("pdf", "epub", "djvu"))) {
      .LibInboxRow(file = name, action = "skip: with its full text")
    } else {
      records <- if (ext == "ris") {
        .LibRis(file = file)
      } else {
        .LibBibRecords(file = file)
      }
      if (nrow(x = records) == 0L) {
        .LibInboxRow(file = name, action = "ask: no records read")
      } else {
        do.call(
          what = rbind,
          args = lapply(
            X = seq_len(length.out = nrow(x = records)),
            FUN = function(i) {
              doi <- records$doi[i]
              if (is.na(x = doi) || !nzchar(x = doi)) {
                .LibInboxRow(
                  file = name,
                  action = "ask: record without a DOI",
                  questions = paste(records$title[i], records$year[i])
                )
              } else {
                .LibInboxRecord(
                  file = file,
                  doi = doi,
                  text = "",
                  library = library,
                  root = root
                )
              }
            }
          )
        )
      }
    }
  } else if (ext %in% c("pdf", "epub", "djvu")) {
    if (ext != "pdf" && beside(exts = "pdf")) {
      .LibInboxRow(file = name, action = "skip: the PDF is used")
    } else {
      found <- .LibIdentify(file = file)
      arxiv_doi <- paste0("10.48550/arXiv.", found$arxiv)
      has_doi <- !is.na(x = found$doi) &&
        !grepl(pattern = "^10\\.48550/", x = found$doi)
      # by DOI, then by a library title on the first page
      by_doi <- integer(length = 0)
      by_title <- integer(length = 0)
      if (nrow(x = library) > 0L) {
        dois <- tolower(x = c(
          found$doi, if (!is.na(x = found$arxiv)) {
            arxiv_doi
          }
        ))
        by_doi <- which(
          x = !is.na(x = library$doi) &
            tolower(x = library$doi) %in% dois[!is.na(x = dois)]
        )
        page <- substr(x = .LibFold(x = found$text), start = 1, stop = 2500)
        titles <- .LibFold(x = library$title)
        by_title <- which(
          x = vapply(
            X = titles,
            FUN = function(title) {
              !is.na(x = title) && nchar(x = title) >= 30L &&
                grepl(pattern = title, x = page, fixed = TRUE)
            },
            FUN.VALUE = logical(length = 1)
          )
        )
        by_title <- by_title[
          order(nchar(x = titles[by_title]), decreasing = TRUE)
        ]
      }
      supplement <- grepl(
        pattern = "suppl|appendi",
        x = name,
        ignore.case = TRUE
      )
      both <- intersect(x = by_doi, y = by_title)
      one <- c(both, by_doi, by_title)[1]
      if (!is.na(x = one)) {
        identifier <- if (one %in% by_doi) {
          paste0("doi:", library$doi[one])
        } else {
          "title"
        }
        if (length(x = both) > 0L && !supplement) {
          .LibInboxMatch(
            file = file,
            identifier = identifier,
            entry = library[one, ],
            root = root
          )
        } else {
          .LibInboxRow(
            file = name,
            action = if (supplement) {
              "ask: a supplement of the entry?"
            } else if (one %in% by_doi) {
              "ask: the entry's DOI is in the file, not its title"
            } else {
              "ask: the entry's title is on the first page"
            },
            identifier = identifier,
            repository = library$repo[one],
            key = library$key[one]
          )
        }
      } else if (has_doi) {
        .LibInboxRecord(
          file = file,
          doi = found$doi,
          text = found$text,
          library = library,
          root = root,
          other = found$other
        )
      } else if (!is.na(x = found$arxiv)) {
        .LibInboxRecord(
          file = file,
          doi = arxiv_doi,
          text = found$text,
          library = library,
          root = root,
          preprint = TRUE
        )
      } else if (!is.na(x = found$isbn)) {
        .LibInboxRow(
          file = name,
          action = "ask: ISBN only, add the entry by hand",
          identifier = paste0("isbn:", found$isbn)
        )
      } else {
        .LibInboxRow(file = name, action = "ask: not identified")
      }
    }
  } else {
    .LibInboxRow(file = name, action = "ask: not a full text, .bib, or .ris")
  }
}
