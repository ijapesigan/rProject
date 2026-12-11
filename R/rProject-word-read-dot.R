.WordRead <- function(docx,
                      changes = c("all", "accept", "reject")) {
  # the paragraphs of a Word file, one row each: text (with "all", the
  # tracked changes are marked {++new++}, {--old--}, and {>>comment<<}),
  # heading, table (in a table), and edits, a list column of data frames
  # (type, author, date, text)
  changes <- match.arg(arg = changes)
  json <- tempfile(fileext = ".json")
  on.exit(expr = unlink(x = json), add = TRUE)
  .WordPandoc(
    args = c(
      normalizePath(path = docx),
      "--from=docx",
      "--to=json",
      paste0("--track-changes=", changes),
      paste0("--output=", json)
    )
  )
  document <- jsonlite::fromJSON(txt = json, simplifyVector = FALSE)
  rows <- list()
  edits <- list()
  heading <- ""
  inline <- function(x) {
    paste(
      vapply(X = x, FUN = one, FUN.VALUE = character(length = 1L)),
      collapse = ""
    )
  }
  span <- function(x) {
    classes <- unlist(x = x$c[[1]][[2]])
    values <- vapply(
      X = x$c[[1]][[3]],
      FUN = function(pair) {
        pair[[2]]
      },
      FUN.VALUE = character(length = 1L)
    )
    names(x = values) <- vapply(
      X = x$c[[1]][[3]],
      FUN = function(pair) {
        pair[[1]]
      },
      FUN.VALUE = character(length = 1L)
    )
    text <- inline(x = x$c[[2]])
    mark <- intersect(
      x = classes,
      y = c("insertion", "deletion", "comment-start")
    )
    if (length(x = mark) == 1L && nzchar(x = text)) {
      author <- c(unname(obj = values["author"]), "unknown")
      edits[[length(x = edits) + 1L]] <<- data.frame(
        type = sub(pattern = "-start", replacement = "", x = mark),
        author = author[!is.na(x = author)][1],
        date = substr(x = values["date"], start = 1L, stop = 10L),
        text = text,
        row.names = NULL
      )
      text <- switch(
        EXPR = mark,
        insertion = paste0("{++", text, "++}"),
        deletion = paste0("{--", text, "--}"),
        paste0("{>>", text, "<<}")
      )
    }
    text
  }
  one <- function(x) {
    switch(
      EXPR = x$t,
      Str = x$c,
      Space = " ",
      SoftBreak = " ",
      LineBreak = " ",
      Math = paste0("$", x$c[[2]], "$"),
      Code = x$c[[2]],
      RawInline = x$c[[2]],
      Image = "[figure]",
      Quoted = paste0("\"", inline(x = x$c[[2]]), "\""),
      Link = inline(x = x$c[[2]]),
      Cite = inline(x = x$c[[2]]),
      Span = span(x = x),
      Note = "",
      inline(x = x$c)
    )
  }
  walk <- function(x,
                   table) {
    if (is.list(x = x)) {
      type <- x[["t"]]
      type <- if (is.character(x = type)) {
        type
      } else {
        ""
      }
      if (type %in% c("Para", "Plain", "Header")) {
        edits <<- list()
        text <- inline(
          x = if (type == "Header") {
            x$c[[3]]
          } else {
            x$c
          }
        )
        if (type == "Header") {
          heading <<- text
        }
        if (nzchar(x = trimws(x = text))) {
          rows[[length(x = rows) + 1L]] <<- list(
            text = trimws(x = text),
            heading = heading,
            table = table,
            edits = do.call(what = rbind, args = edits)
          )
        }
      } else {
        for (i in x) {
          walk(x = i, table = table || type == "Table")
        }
      }
    }
  }
  walk(x = document$blocks, table = FALSE)
  field <- function(name,
                    value) {
    vapply(
      X = rows,
      FUN = function(row) {
        row[[name]]
      },
      FUN.VALUE = value
    )
  }
  out <- data.frame(
    text = field(name = "text", value = character(length = 1L)),
    heading = field(name = "heading", value = character(length = 1L)),
    table = field(name = "table", value = logical(length = 1L))
  )
  out$edits <- lapply(
    X = rows,
    FUN = function(row) {
      row$edits
    }
  )
  out
}
