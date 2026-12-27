.SubmittedDiffers <- function(path,
                              stems) {
  # the sources of the documents (.setup/latex/<stem>.Rtex or .tex) that
  # differ from the private commit (.verify), or that it does not have:
  # the files of the round were then built from text that is not sent yet.
  # NA without a clone of the private repository
  private <- file.path(path, ".verify")
  out <- NA_character_
  if (dir.exists(paths = file.path(private, ".git"))) {
    files <- file.path(
      ".setup",
      "latex",
      paste0(rep(x = stems, each = 2L), c(".Rtex", ".tex"))
    )
    files <- files[file.exists(file.path(path, files))]
    same <- vapply(
      X = files,
      FUN = function(file) {
        sent <- file.path(private, file)
        file.exists(sent) && identical(
          x = unname(obj = tools::md5sum(files = file.path(path, file))),
          y = unname(obj = tools::md5sum(files = sent))
        )
      },
      FUN.VALUE = logical(length = 1L)
    )
    out <- files[!same]
  }
  out
}
