.LogBase <- function(path,
                     private) {
  # the files of the last push that this project's own index records
  # (.setup/logs/index.md here, not in the clone): the newest row whose
  # commit the clone of the private repository has. It is what this folder
  # is known to have held, so a file of it that is missing here was deleted
  # here. A file that entered the private repository later (a push from
  # another machine that this folder is behind, a file the user added in
  # Overleaf) is not in it. NULL: no recorded push, so nothing is known.
  index <- file.path(path, ".setup", "logs", "index.md")
  base <- NULL
  if (!is.null(x = private) && file.exists(index)) {
    commits <- vapply(
      X = strsplit(
        x = readLines(con = index, warn = FALSE),
        split = "|",
        fixed = TRUE
      ),
      FUN = function(cells) {
        trimws(x = c(cells, "", "")[3])
      },
      FUN.VALUE = character(length = 1)
    )
    commits <- unique(
      x = commits[grepl(pattern = "^[0-9a-f]{7,40}$", x = commits)]
    )
    for (sha in commits) {
      if (is.null(x = base)) {
        files <- .VerifyGit(
          private = private,
          args = c(
            "-c",
            "core.quotepath=off",
            "ls-tree",
            "-r",
            "--name-only",
            sha
          )
        )
        if (length(x = files) > 0L) {
          base <- as.character(x = files)
        }
      }
    }
  }
  base
}
