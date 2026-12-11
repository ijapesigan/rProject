.LatexWordFloats <- function(text,
                             labels) {
  # each table and figure as text in the APA order: the number, the title,
  # the table or image, and the note. Pandoc drops the caption of a
  # threeparttable, the numbers, and the notes of apa7
  pattern <- paste0(
    "(?s)\\\\begin\\{((?:sideways)?(table|figure)\\*?)\\}(\\[[^]]*\\])?",
    "(.*?)\\\\end\\{\\1\\}"
  )
  matches <- gregexpr(pattern = pattern, text = text, perl = TRUE)
  floats <- regmatches(x = text, m = matches)[[1]]
  drop <- function(args) {
    ""
  }
  one <- function(float) {
    kind <- sub(
      pattern = pattern,
      replacement = "\\2",
      x = float,
      perl = TRUE
    )
    body <- sub(pattern = pattern, replacement = "\\4", x = float, perl = TRUE)
    # with subfigures, the caption of the whole figure is the last one
    title <- NULL
    from <- 1L
    repeat {
      found <- .LatexWordArgs(text = body, command = "caption", from = from)
      if (is.null(x = found)) {
        break
      }
      title <- found
      from <- found$end + 1L
      if (!grepl(pattern = "\\begin{subfigure}", x = body, fixed = TRUE)) {
        break
      }
    }
    rest <- body
    key <- NA_character_
    if (!is.null(x = title)) {
      rest <- paste0(
        substr(x = body, start = 1L, stop = title$start - 1L),
        substring(text = body, first = title$end + 1L)
      )
      # the label of the float follows its caption (or is inside it)
      after <- paste0(
        title$args[1],
        substring(text = body, first = title$end + 1L)
      )
      key <- c(
        .LatexWordArgs(text = after, command = "label")$args,
        NA_character_
      )[1]
    }
    notes <- character(length = 0L)
    for (command in c("figurenote", "tablenote")) {
      found <- .LatexWordArgs(text = rest, command = command)
      if (!is.null(x = found)) {
        notes <- c(notes, paste0("\\textit{Note.} ", found$args[1]))
        rest <- .LatexWordReplace(text = rest, command = command, fun = drop)
      }
    }
    rest <- .LatexWordReplace(text = rest, command = "label", fun = drop)
    rest <- gsub(pattern = "\\\\centering\\b", replacement = "", x = rest)
    number <- unname(obj = labels[key])
    paste(
      c(
        "",
        if (!is.null(x = title)) {
          c(
            "\\begin{wordplain}",
            paste0(
              "\\textbf{",
              ifelse(test = kind == "table", yes = "Table", no = "Figure"),
              if (!is.na(x = number)) {
                paste0(" ", number)
              },
              "}"
            ),
            "",
            paste0(
              "\\textit{",
              .LatexWordReplace(
                text = title$args[1],
                command = "label",
                fun = drop
              ),
              "}"
            ),
            "\\end{wordplain}",
            ""
          )
        },
        trimws(x = rest),
        "",
        if (length(x = notes) > 0L) {
          c("\\begin{wordplain}", notes, "\\end{wordplain}", "")
        }
      ),
      collapse = "\n"
    )
  }
  regmatches(x = text, m = matches) <- list(
    vapply(
      X = floats,
      FUN = one,
      FUN.VALUE = character(length = 1L),
      USE.NAMES = FALSE
    )
  )
  text
}
