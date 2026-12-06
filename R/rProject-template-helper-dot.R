.TemplateHelper <- function(path,
                            sources) {
  # TRUE when a LaTeX document of the project calls a texHelper function:
  # Overleaf then needs the files, all of them (they call each other). The
  # preamble functions do not count: every document names them, and the one
  # that Overleaf runs is a tier 1 file
  rtex <- list.files(
    path = file.path(path, ".setup", "latex"),
    pattern = "\\.Rtex$",
    full.names = TRUE
  )
  lines <- unlist(x = lapply(X = sources, FUN = readLines, warn = FALSE))
  pattern <- "^(\\.[A-Za-z0-9]+) <- function.*$"
  functions <- sub(
    pattern = pattern,
    replacement = "\\1",
    x = grep(pattern = pattern, x = lines, value = TRUE)
  )
  functions <- functions[!startsWith(x = functions, prefix = ".Preamble")]
  if (length(x = rtex) == 0L || length(x = functions) == 0L) {
    out <- FALSE
  } else {
    out <- any(
      grepl(
        pattern = paste0(
          "(^|[^A-Za-z0-9._])\\.(",
          paste(substring(text = functions, first = 2L), collapse = "|"),
          ")\\("
        ),
        x = unlist(x = lapply(X = rtex, FUN = readLines, warn = FALSE))
      )
    )
  }
  out
}
