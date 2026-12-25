.LatexLetterKeys <- function(tex) {
  # a knitted response letter (it loads rproject-revision with the option
  # letter): the pages .RevisionPagesTex() wrote (key = page), the keys
  # that \pg and \pp cite without a page (absent: they print "??"), and
  # whether the letter notes that its pages are missing or from an earlier
  # build (stale). A file that is missing or is not a letter: letter FALSE
  lines <- character(length = 0L)
  if (file.exists(tex)) {
    lines <- sub(
      pattern = "(^|[^\\\\])%.*$",
      replacement = "\\1",
      x = readLines(con = tex, warn = FALSE)
    )
  }
  define <- "\\\\@namedef\\{revpage@([^}]+)\\}\\{([^}]*)\\}"
  found <- unlist(
    x = regmatches(x = lines, m = gregexpr(pattern = define, text = lines))
  )
  pages <- stats::setNames(
    object = sub(pattern = define, replacement = "\\2", x = found),
    nm = sub(pattern = define, replacement = "\\1", x = found)
  )
  cited <- unlist(
    x = regmatches(
      x = lines,
      m = gregexpr(
        pattern = "\\\\p[pg]\\{[A-Za-z0-9:._-]+\\}",
        text = lines
      )
    )
  )
  cited <- unique(
    x = gsub(pattern = "^\\\\p[pg]\\{|\\}$", replacement = "", x = cited)
  )
  list(
    letter = any(
      grepl(
        pattern = paste0(
          "\\\\usepackage\\[[^]]*\\bletter\\b[^]]*\\]",
          "\\{[^}]*rproject-revision\\}"
        ),
        x = lines
      )
    ),
    pages = pages,
    absent = setdiff(x = cited, y = names(x = pages)),
    stale = any(
      grepl(
        pattern = paste0(
          "Page numbers (are not available|come from an earlier build)"
        ),
        x = lines
      )
    )
  )
}
