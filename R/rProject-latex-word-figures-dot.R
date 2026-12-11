.LatexWordFigures <- function(text,
                              folder) {
  # Word does not show PDF figures: write a PNG (300 dpi) next to each PDF
  # in the folder, and use it in the text
  pattern <- "(\\\\includegraphics\\*?(\\[[^]]*\\])?\\{)([^}]*)(\\})"
  matches <- gregexpr(pattern = pattern, text = text)
  one <- function(graphic) {
    file <- sub(pattern = pattern, replacement = "\\3", x = graphic)
    pdf <- ifelse(
      test = grepl(pattern = "\\.pdf$", x = file, ignore.case = TRUE),
      yes = file,
      no = paste0(file, ".pdf")
    )
    if (file.exists(file.path(folder, pdf))) {
      png <- sub(
        pattern = "\\.pdf$",
        replacement = "",
        x = pdf,
        ignore.case = TRUE
      )
      if (!nzchar(x = Sys.which(names = "pdftoppm"))) {
        stop(
          "\n\npdftoppm not found: use an image that has it.\n\n",
          call. = FALSE
        )
      }
      system2(
        command = "pdftoppm",
        args = c(
          "-png", "-r", "300", "-singlefile",
          .ShellQuote(x = file.path(folder, c(pdf, png)))
        )
      )
      graphic <- sub(
        pattern = pattern,
        replacement = paste0("\\1", png, ".png\\4"),
        x = graphic
      )
    }
    graphic
  }
  regmatches(x = text, m = matches) <- list(
    vapply(
      X = regmatches(x = text, m = matches)[[1]],
      FUN = one,
      FUN.VALUE = character(length = 1L),
      USE.NAMES = FALSE
    )
  )
  text
}
