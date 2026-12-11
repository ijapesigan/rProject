.LatexWordTitle <- function(text) {
  # the title page of an apa7 document as plain LaTeX, in the place of
  # \maketitle: pandoc keeps the title but drops the authors, affiliations,
  # author note, abstract, and keywords
  argument <- function(command) {
    found <- .LatexWordArgs(text = text, command = command)
    c(found$args, NA_character_)[1]
  }
  items <- function(command) {
    value <- argument(command = command)
    if (is.na(x = value)) {
      character(length = 0L)
    } else {
      .LatexWordSplit(x = value)
    }
  }
  names <- items(command = "authorsnames")
  places <- items(command = "authorsaffiliations")
  marks <- .LatexWordArgs(text = text, command = "authorsnames")$optional
  if (!is.null(x = marks) && !is.na(x = marks)) {
    marks <- .LatexWordSplit(x = marks)
    if (length(x = marks) == length(x = names)) {
      names <- paste0(names, "\\textsuperscript{", marks, "}")
    }
    places <- paste0(
      "\\textsuperscript{",
      seq_along(along.with = places),
      "}",
      places
    )[seq_along(along.with = places)]
  }
  if (length(x = names) == 0L) {
    # one author: \author{} and \affiliation{}
    names <- argument(command = "author")
    places <- argument(command = "affiliation")
  }
  front <- c(paste(names, collapse = ", "), places)
  front <- front[!is.na(x = front) & nzchar(x = front) & front != "NA"]
  section <- function(title,
                      body) {
    if (is.na(x = body)) {
      character(length = 0L)
    } else {
      c(paste0("\\section*{", title, "}"), "", body, "")
    }
  }
  note <- argument(command = "authornote")
  if (!is.na(x = note)) {
    note <- .LatexWordReplace(
      text = note,
      command = "addORCIDlink",
      fun = function(args) {
        paste0(args[1], " (\\url{https://orcid.org/", args[2], "})")
      },
      n = 2L
    )
  }
  keywords <- argument(command = "keywords")
  block <- c(
    if (length(x = front) > 0L) {
      c(
        "\\begin{wordcenter}",
        paste(front, collapse = "\n\n"),
        "\\end{wordcenter}",
        ""
      )
    },
    section(title = "Author Note", body = note),
    section(title = "Abstract", body = argument(command = "abstract")),
    if (!is.na(x = keywords)) {
      c(paste0("\\textit{Keywords:} ", keywords), "")
    }
  )
  block <- paste(block, collapse = "\n")
  parts <- strsplit(x = text, split = "\\maketitle", fixed = TRUE)[[1]]
  if (length(x = parts) > 1L) {
    text <- paste0(
      parts[1],
      block,
      paste(parts[-1], collapse = "\\maketitle")
    )
  }
  # used above: pandoc would warn about them or print them
  for (command in c("authornote", "abstract", "keywords", "shorttitle")) {
    text <- .LatexWordReplace(
      text = text,
      command = command,
      fun = function(args) {
        ""
      }
    )
  }
  text
}
