.LatexMakeLetters <- function(path,
                              clean) {
  # a response letter gets its page numbers while it is knitted, from the
  # <manuscript>-revpages.csv that the manuscript writes while it is
  # compiled, so a letter knitted before that has the pages of the build
  # before (none in a clean build). After LatexCompile(): knit and compile
  # again each letter whose pages differ from the new file. One pass is
  # enough, since the letter does not change the manuscript. A key that
  # still has no page has no \revlabel: a warning names it
  latex <- file.path(path, ".setup", "latex")
  pdf <- file.path(latex, "pdf")
  tex_folder <- file.path(path, "detritus", "tex")
  stems <- sub(
    pattern = "\\.Rtex$",
    replacement = "",
    x = list.files(path = latex, pattern = "\\.Rtex$")
  )
  flat <- function(pages) {
    sort(x = paste(names(x = pages), pages))
  }
  for (stem in stems) {
    knitted <- file.path(tex_folder, paste0(stem, ".tex"))
    keys <- .LatexLetterKeys(tex = knitted)
    if (keys$letter) {
      # the manuscripts the letter's source names, else every pages file
      source <- readLines(
        con = file.path(latex, paste0(stem, ".Rtex")),
        warn = FALSE
      )
      named <- regmatches(
        x = source,
        m = regexpr(
          pattern = "manuscript[ \t]*=[ \t]*\"[^\"]+\"",
          text = source
        )
      )
      named <- gsub(pattern = "^[^\"]*\"|\"$", replacement = "", x = named)
      csv <- file.path(pdf, paste0(named, "-revpages.csv"))
      if (length(x = named) == 0) {
        csv <- list.files(
          path = pdf,
          pattern = "-revpages\\.csv$",
          full.names = TRUE
        )
      }
      now <- unlist(
        x = lapply(
          X = csv[file.exists(csv)],
          FUN = readLines,
          warn = FALSE
        )
      )
      now <- now[grepl(pattern = ",", x = now, fixed = TRUE)]
      key <- trimws(x = sub(pattern = ",.*$", replacement = "", x = now))
      value <- trimws(x = sub(pattern = "^[^,]*,", replacement = "", x = now))
      keep <- key != "view" & !duplicated(x = key)
      now <- stats::setNames(object = value[keep], nm = key[keep])
      if (
        keys$stale ||
          !identical(x = flat(pages = now), y = flat(pages = keys$pages))
      ) {
        message(
          paste0(
            "\n\nLatexMake: ",
            stem,
            ": the page numbers of the manuscript changed;",
            " knitting and compiling the letter again.\n\n"
          )
        )
        LatexKnit(path = path, file = stem)
        LatexCompile(path = path, clean = clean, file = stem)
        keys <- .LatexLetterKeys(tex = knitted)
      }
      if (length(x = keys$absent) > 0) {
        warning(
          paste0(
            "\n\nLatexMake: ",
            stem,
            ": no page (\"??\") for: ",
            paste(keys$absent, collapse = ", "),
            ". The manuscript has no \\revlabel with that name.\n\n"
          ),
          call. = FALSE
        )
      }
    }
  }
  invisible(x = NULL)
}
