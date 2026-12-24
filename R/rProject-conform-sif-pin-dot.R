.ConformSifPin <- function(path,
                           type) {
  # a manuscript or a talk freezes its image: .sif/pull.sh pins it by
  # digest (rp sif-pin); the other types use the current docs.sif and have
  # no pull.sh
  pull <- file.path(path, ".sif", "pull.sh")
  pinned <- file.exists(pull) && any(
    grepl(
      pattern = "docker://[A-Za-z0-9_./-]+@sha256:[0-9a-f]{64}",
      x = readLines(con = pull, warn = FALSE)
    )
  )
  built <- file.exists(file.path(path, ".sif", "build.sh"))
  frozen <- any(type %in% c("man", "manuscript", "talk"))
  missing <- frozen && !pinned && !built
  extra <- !frozen && file.exists(pull)
  .ConformRow(
    rule = "sif-pin",
    class = "decide",
    file = if (missing || extra) {
      file.path(".sif", "pull.sh")
    } else {
      character(length = 0L)
    },
    message = if (extra) {
      paste(
        "only a manuscript or a talk pins its image;",
        "this type uses the current docs.sif"
      )
    } else {
      paste(
        "a manuscript or a talk pins its image by digest:",
        "rp sif-pin <project> <namespace>/<name>@sha256:<digest>"
      )
    }
  )
}
