.SendScan <- function(path,
                      files) {
  # stop before anything is copied or committed: a listed file is a secret
  # file by its name (the rule of .VerifyChanges()), or SecretScan() finds a
  # token in one; only the listed files are scanned, from a temporary copy
  named <- files[
    grepl(
      pattern = "secrets(?!can)|(^|/)\\.Renviron$",
      x = files,
      perl = TRUE
    )
  ]
  if (length(x = named) > 0L) {
    stop(
      paste0(
        "\n\nSecret files are never sent: ",
        paste(named, collapse = ", "),
        "\n\n"
      ),
      call. = FALSE
    )
  }
  copy <- tempfile(pattern = "send")
  dir.create(path = copy)
  on.exit(
    expr = unlink(x = copy, recursive = TRUE),
    add = TRUE
  )
  for (file in files) {
    target <- file.path(copy, file)
    dir.create(
      path = dirname(path = target),
      showWarnings = FALSE,
      recursive = TRUE
    )
    file.copy(from = file.path(path, file), to = target)
  }
  findings <- suppressWarnings(
    expr = suppressMessages(
      expr = SecretScan(path = copy, max_size = Inf, error = FALSE)
    )
  )
  if (nrow(x = findings) > 0L) {
    stop(
      paste0(
        "\n\nPossible secrets in the listed files; nothing was committed:\n",
        paste0(
          findings$file,
          ":",
          findings$line,
          " [",
          findings$type,
          "]",
          collapse = "\n"
        ),
        "\nRemove them and rotate the tokens.\n\n"
      ),
      call. = FALSE
    )
  }
  invisible(x = files)
}
