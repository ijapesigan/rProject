.PublicScripts <- function(path,
                           exported) {
  # DataAnalysis() sources every public script of these folders in the
  # public CI: a public script that names a script the .gitignore holds
  # back fails there. Names in comments do not count.
  folders <- c(".setup/data-analysis", ".setup/data-process")
  scripts <- unlist(
    x = lapply(
      X = folders,
      FUN = function(folder) {
        file.path(
          folder,
          list.files(
            path = file.path(path, folder),
            pattern = "\\.[Rr]$",
            recursive = TRUE
          )
        )
      }
    )
  )
  public <- intersect(x = scripts, y = exported)
  held <- setdiff(x = scripts, y = exported)
  problems <- character(length = 0L)
  if (length(x = public) > 0L && length(x = held) > 0L) {
    problems <- unlist(
      x = lapply(
        X = public,
        FUN = function(file) {
          code <- sub(
            pattern = "#.*$",
            replacement = "",
            x = readLines(con = file.path(path, file), warn = FALSE)
          )
          named <- unlist(
            x = regmatches(
              x = code,
              m = gregexpr(
                pattern = "[A-Za-z0-9_.-]+\\.[Rr](?![A-Za-z0-9_.-])",
                text = code,
                perl = TRUE
              )
            )
          )
          missing <- held[basename(path = held) %in% named]
          paste0(
            file,
            " names ",
            missing,
            " (held back by .gitignore; the public CI would fail)"
          )[seq_along(along.with = missing)]
        }
      )
    )
  }
  as.character(x = problems)
}
