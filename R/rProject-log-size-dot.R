.LogSize <- function(path,
                     files) {
  # Overleaf caps a file at 50 MB and an editable text file at 2 MB: a
  # larger file cannot be added to the project, so it is not listed
  files <- files[file.exists(file.path(path, files))]
  mb <- file.size(file.path(path, files)) / 1024^2
  text <- vapply(
    X = file.path(path, files),
    FUN = .SizeCheckIsText,
    FUN.VALUE = logical(length = 1L)
  )
  over <- mb > 50 | (text & mb > 2)
  if (any(over)) {
    stop(
      paste0(
        "\n\nOver the Overleaf limits (50 MB a file, 2 MB a text file):\n",
        paste0(
          "- ",
          files[over],
          sprintf(fmt = " (%.1f MB)", mb[over]),
          collapse = "\n"
        ),
        "\n\nShrink each file (a summary, .Rds, xz), or keep it out of the",
        " project (a data repository). Nothing was written.\n\n"
      ),
      call. = FALSE
    )
  }
  invisible(x = files)
}
