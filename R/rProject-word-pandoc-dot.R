.WordPandoc <- function(args,
                        folder = getwd()) {
  # run pandoc in a folder; returns its messages, and stops when it fails
  pandoc <- Sys.which(names = "pandoc")
  if (!nzchar(x = pandoc)) {
    stop("\n\npandoc not found: use an image that has it.\n\n", call. = FALSE)
  }
  owd <- setwd(dir = folder)
  on.exit(expr = setwd(dir = owd), add = TRUE)
  messages <- suppressWarnings(
    expr = system2(
      command = unname(obj = pandoc),
      args = .ShellQuote(x = args),
      stdout = TRUE,
      stderr = TRUE
    )
  )
  if (!is.null(x = attr(x = messages, which = "status"))) {
    stop(
      paste0("\n\npandoc failed:\n", paste(messages, collapse = "\n"), "\n\n"),
      call. = FALSE
    )
  }
  as.character(x = messages)
}
