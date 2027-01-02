.TemplateKept <- function(path,
                          files) {
  # template files kept in Overleaf as regular files (uploaded, compared,
  # and listed in the log): the files Overleaf needs to compile (tier 1),
  # the Makefile (make needs it to run at all), the .gitignore files (a
  # fresh clone keeps its export rules), but not in the folders that make
  # writes whole, and the texHelper files where a document calls them.
  # Without Overleaf (.TemplateDropped()), only the Makefile and the
  # .gitignore files
  made <- c(".github", ".setup/repo", ".setup/scripts")
  dropped <- .TemplateDropped(path = path)
  kept <- (files$tier == "1" & !dropped) | files$path == "Makefile" | (
    basename(path = files$path) == ".gitignore" &
      !(dirname(path = files$path) %in% made)
  )
  helper <- startsWith(
    x = files$path,
    prefix = ".setup/r-miscellaneous/texHelper/"
  )
  if (!dropped && any(helper & !kept)) {
    kept <- kept | (
      helper & .TemplateHelper(path = path, sources = files$source[helper])
    )
  }
  kept
}
