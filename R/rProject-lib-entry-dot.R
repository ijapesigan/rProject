.LibEntry <- function(record,
                      library = NULL) {
  # a draft entry from a Crossref record: type, key, repo, fields, and the
  # questions the user must answer; never invents a field
  first <- function(x) {
    # Crossref may nest a value one level deeper (list(list(2012)))
    x <- unlist(x = x, use.names = FALSE)
    if (is.null(x = x) || length(x = x) == 0L) {
      NA_character_
    } else {
      as.character(x = x[[1]])
    }
  }
  ymd <- function(x) {
    parts <- unlist(x = x$`date-parts`)
    if (length(x = parts) == 0L || is.na(x = parts[1])) {
      NA_character_
    } else if (length(x = parts) >= 2L) {
      sprintf(
        fmt = "%04d-%02d",
        as.integer(x = parts[1]),
        as.integer(x = parts[2])
      )
    } else {
      sprintf(fmt = "%04d", as.integer(x = parts[1]))
    }
  }
  questions <- character(length = 0)
  # Crossref's text: XML entities, JATS tags, and line breaks in titles
  plain <- function(x) {
    if (is.null(x = x) || is.na(x = x)) {
      NA_character_
    } else {
      x <- gsub(pattern = "<[^>]+>", replacement = "", x = x)
      trimws(
        x = gsub(
          pattern = "[[:space:]]+",
          replacement = " ",
          x = .LibXmlDecode(x = x)
        )
      )
    }
  }
  # a name in capitals only, in title case
  recase <- function(x) {
    if (!is.na(x = x) && grepl(pattern = "^[^a-z]*[A-Z]{3}[^a-z]*$", x = x)) {
      gsub(
        pattern = "(^|[ '-])([a-z])",
        replacement = "\\1\\U\\2",
        x = tolower(x = x),
        perl = TRUE
      )
    } else {
      x
    }
  }
  # Crossref's people: a person listed twice once, no missing given names
  clean_people <- function(list) {
    list <- lapply(
      X = list,
      FUN = function(p) {
        family <- plain(x = first(p$family))
        given <- plain(x = first(p$given))
        name <- plain(x = first(p$name))
        out <- list()
        if (!is.na(x = family)) {
          out$family <- recase(x = family)
        }
        if (!is.na(x = given)) {
          out$given <- recase(x = given)
        }
        if (!is.na(x = name)) {
          out$name <- name
        }
        out
      }
    )
    list[!duplicated(x = list)]
  }
  record$author <- clean_people(list = record$author)
  record$editor <- clean_people(list = record$editor)
  types <- c(
    "journal-article" = "Article",
    "book" = "Book",
    "monograph" = "Book",
    "edited-book" = "Book",
    "reference-book" = "Book",
    "book-chapter" = "InBook",
    "book-section" = "InBook",
    "book-part" = "InBook",
    "report" = "Report",
    "dissertation" = "Thesis",
    "posted-content" = "Unpublished"
  )
  crossref_type <- first(record$type)
  type <- c(types[crossref_type], "Misc")[1]
  if (is.na(x = types[crossref_type])) {
    questions <- c(
      questions,
      paste0("Crossref type '", crossref_type, "': Misc is a guess; check it.")
    )
  }
  repo_type <- switch(
    EXPR = type,
    Article = "article",
    Unpublished = "article",
    Book = "book",
    InBook = "book",
    "manual"
  )
  # people: given and family names, accents as LaTeX
  people <- function(list) {
    vapply(
      X = list,
      FUN = function(p) {
        if (!is.null(x = p$name)) {
          paste0("{", .LibLatex(x = p$name), "}")
        } else {
          family <- .LibLatex(x = first(p$family), escape = FALSE)
          if (grepl(pattern = " ", x = family)) {
            family <- paste0("{", family, "}")
          }
          given <- first(p$given)
          given <- ifelse(
            test = is.na(x = given),
            yes = "",
            no = .LibLatex(x = given, escape = FALSE)
          )
          trimws(x = paste(given, family))
        }
      },
      FUN.VALUE = character(length = 1)
    )
  }
  authors <- people(list = record$author)
  editors <- people(list = record$editor)
  families <- vapply(
    X = c(
      record$author, if (length(x = record$author) == 0L) {
        record$editor
      }
    ),
    FUN = function(p) {
      c(p$family, p$name, "")[1]
    },
    FUN.VALUE = character(length = 1)
  )
  given <- vapply(
    X = c(record$author, record$editor),
    FUN = function(p) {
      c(p$given, "")[1]
    },
    FUN.VALUE = character(length = 1)
  )
  if (any(grepl(pattern = "^([A-Z]\\.[[:space:]-]*)+$", x = given))) {
    questions <- c(
      questions,
      paste(
        "Crossref gives initials only: add full given names",
        "from the publisher, the work, or ORCID."
      )
    )
  }
  # the issue (print) date, not the online-first date
  date <- ymd(record$`published-print`)
  if (is.na(x = date)) {
    date <- ymd(record$`journal-issue`$`published-print`)
  }
  if (is.na(x = date)) {
    date <- ymd(record$issued)
    if (!is.null(x = record$`published-online`) && type == "Article") {
      questions <- c(
        questions,
        paste0(
          "No print issue yet: the date is the online date (",
          date,
          "). ",
          "Recheck the year (and key, file, repository) when the issue appears."
        )
      )
    }
  }
  year <- substr(x = date, start = 1, stop = 4)
  decade <- paste0(
    floor(x = as.integer(x = year) / 10) * 10,
    "-",
    floor(x = as.integer(x = year) / 10) * 10 + 9
  )
  title <- plain(x = first(record$title))
  subtitle <- plain(x = first(record$subtitle))
  if (!is.na(x = subtitle)) {
    title <- paste0(title, ": ", subtitle)
  }
  title <- .LibTitle(x = .LibLatex(x = title))
  container <- .LibLatex(x = plain(x = first(record$`container-title`)))
  pages <- gsub(
    pattern = "[-\u2013]+",
    replacement = "--",
    x = first(record$page)
  )
  if (!is.na(
    x = pages
  ) && !grepl(pattern = "--", x = pages) && type != "Book") {
    questions <- c(
      questions,
      paste(
        "Crossref gives only the first page:",
        "add the last page from the publisher or the work."
      )
    )
  }
  abstract <- first(record$abstract)
  if (!is.na(x = abstract)) {
    abstract <- gsub(pattern = "<[^>]+>", replacement = " ", x = abstract)
    abstract <- .LibXmlDecode(x = abstract)
    abstract <- gsub(pattern = "[[:space:]]+", replacement = " ", x = abstract)
    abstract <- sub(
      pattern = "^[[:space:]]*Abstract[[:space:]]+",
      replacement = "",
      x = trimws(x = abstract)
    )
    abstract <- .LibLatex(x = abstract)
  } else {
    pubmed <- .LibPubMed(doi = first(record$DOI))
    abstract <- NA_character_
    if (!is.null(x = pubmed)) {
      abstract <- .LibPubMedAbstract(xml = pubmed$xml)
    }
    if (!is.na(x = abstract)) {
      questions <- c(
        questions,
        paste0(
          "Abstract from PubMed ",
          pubmed$pmid,
          " (not Crossref): record the source in the log;",
          " check that it is the published abstract."
        )
      )
    } else {
      questions <- c(
        questions,
        paste(
          "No abstract in Crossref or PubMed: look for it on the",
          "publisher's page (final version)."
        )
      )
    }
  }
  issn <- first(record$ISSN)
  publisher <- .LibLatex(x = plain(x = first(record$publisher)))
  # a book's Crossref issue is often its year, and a first edition is not
  # written
  number <- first(record$issue)
  edition <- first(record$`edition-number`)
  if (type %in% c("Book", "InBook") && number %in% year) {
    number <- NA_character_
  }
  if (edition %in% c("0", "1")) {
    edition <- NA_character_
  }
  # reuse the library's ISSN and publisher for the same journal
  if (!is.null(x = library) && !is.na(x = container) && type == "Article") {
    same <- library[library$journaltitle %in% container, , drop = FALSE]
    if (nrow(x = same) > 0L) {
      issn <- c(same$issn[!is.na(x = same$issn)], issn)[1]
      publisher <- c(same$publisher[!is.na(x = same$publisher)], publisher)[1]
    }
  }
  fields <- c(
    author = ifelse(
      test = length(x = authors) > 0L,
      yes = paste(authors, collapse = " and "),
      no = NA_character_
    ),
    editor = ifelse(
      test = length(x = editors) > 0L,
      yes = paste(editors, collapse = " and "),
      no = NA_character_
    ),
    date = date,
    title = title,
    journaltitle = if (type == "Article") {
      container
    } else {
      NA
    },
    booktitle = if (type == "InBook") {
      container
    } else {
      NA
    },
    doi = first(record$DOI),
    issn = if (type == "Article") {
      issn
    } else {
      NA
    },
    isbn = if (type %in% c("Book", "InBook")) {
      first(record$ISBN)
    } else {
      NA
    },
    number = number,
    pages = pages,
    volume = first(record$volume),
    edition = edition,
    abstract = abstract,
    publisher = publisher
  )
  fields <- fields[!is.na(x = fields)]
  questions <- c(
    questions,
    paste(
      "Check the title's capitalization",
      "(proper nouns stay capitalized, in braces)."
    )
  )
  key <- .LibKey(families = families, year = year)
  list(
    type = type,
    key = key,
    repo = paste0("lib-", decade, "-", repo_type),
    fields = fields,
    questions = questions
  )
}
