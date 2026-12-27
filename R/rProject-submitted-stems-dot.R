.SubmittedStems <- function(path,
                            file = NULL) {
  # the documents of a round: every LaTeX document of the project that
  # LatexClean() wrote (a source in .setup/latex/ and a clean PDF), or the
  # ones named in file; it stops when a named one has no clean copy, or
  # when there is none at all
  latex <- file.path(path, ".setup", "latex")
  sources <- list.files(path = latex, pattern = "\\.(Rtex|tex)$")
  stems <- unique(
    x = sub(pattern = "\\.(Rtex|tex)$", replacement = "", x = sources)
  )
  has <- file.exists(file.path(latex, "clean", stems, paste0(stems, ".pdf")))
  if (is.null(x = file)) {
    out <- stems[has]
  } else {
    out <- unique(
      x = sub(
        pattern = "\\.(Rtex|tex)$",
        replacement = "",
        x = basename(path = file)
      )
    )
  }
  missing <- out[!(out %in% stems[has])]
  if (length(x = out) == 0L || length(x = missing) > 0L) {
    stop(
      paste0(
        "\n\nSubmitted: no clean copy (a source in .setup/latex/ and",
        " .setup/latex/clean/<stem>/<stem>.pdf)",
        ifelse(
          test = length(x = missing) > 0L,
          yes = paste0(" of ", paste(missing, collapse = ", ")),
          no = ""
        ),
        ". Run make latexclean.\n\n"
      ),
      call. = FALSE
    )
  }
  sort(x = out)
}
