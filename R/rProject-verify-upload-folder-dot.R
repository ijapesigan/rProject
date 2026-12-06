.VerifyUploadFolder <- function(path,
                                log_file,
                                upload,
                                dest = .UploadDest(path = path)) {
  # the change set's upload folder (<date>-<project>-<topic>, the newest one),
  # when it exists: a file in it that the log does not list, or that make
  # writes (tier 2, not kept), was added by hand; a warning, never a failure
  topic <- sub(
    pattern = "^[0-9]{4}-[0-9]{2}-[0-9]{2}-(.*)\\.md$",
    replacement = "\\1",
    x = basename(path = log_file)
  )
  folders <- list.files(
    path = dest,
    pattern = paste0(
      "^[0-9]{4}-[0-9]{2}-[0-9]{2}-",
      .VerifyProject(path = path),
      "-",
      topic,
      "$"
    ),
    full.names = TRUE
  )
  folders <- folders[dir.exists(paths = folders)]
  if (length(x = folders) == 0L) {
    out <- c(status = "pass", detail = "no upload folder found")
  } else {
    folder <- sort(x = folders, decreasing = TRUE)[1]
    files <- list.files(
      path = folder,
      recursive = TRUE,
      all.files = TRUE,
      no.. = TRUE
    )
    unlisted <- setdiff(x = files, y = upload)
    made <- files[!.UploadSet(path = path, files = files)]
    bad <- union(x = unlisted, y = made)
    out <- if (length(x = bad) == 0L) {
      c(
        status = "pass",
        detail = paste0(basename(path = folder), ": every file is listed")
      )
    } else {
      c(
        status = "warn",
        detail = paste0(
          basename(path = folder),
          ": ",
          paste(
            c(
              if (length(x = unlisted) > 0L) {
                paste0(
                  "not in the log: ",
                  paste(utils::head(x = unlisted, n = 20L), collapse = ", ")
                )
              },
              if (length(x = made) > 0L) {
                paste0(
                  "written by make project: ",
                  paste(utils::head(x = made, n = 20L), collapse = ", ")
                )
              }
            ),
            collapse = "; "
          )
        )
      )
    }
  }
  out
}
