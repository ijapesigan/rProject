.LintShFiles <- function(path) {
  # the scripts the public "Shell Check" run reads: every `.sh` file, and a
  # file without an extension that starts with a shell shebang
  # (`.setup/scripts/rp`). `inst/` is read too (the template copies):
  # `.LintList()` skips it.
  inst <- file.path(path, "inst")
  files <- .LintList(path = path, pattern = "(\\.sh|(^|/)[^./][^/.]*)$")
  if (dir.exists(paths = inst)) {
    more <- list.files(path = inst, all.files = TRUE, recursive = TRUE)
    more <- more[grepl(pattern = "(\\.sh|(^|/)[^./][^/.]*)$", x = more)]
    files <- c(files, file.path("inst", more))
  }
  script <- grepl(pattern = "\\.sh$", x = files)
  shebang <- vapply(
    X = file.path(path, files),
    FUN = function(file) {
      first <- tryCatch(
        expr = suppressWarnings(
          expr = readLines(con = file, n = 1L, warn = FALSE)
        ),
        error = function(e) {
          character(length = 0L)
        }
      )
      length(x = first) == 1L && grepl(
        pattern = "^#! ?/[^ ]*[/ ](env +)?(ba|da|k)?sh( |$)",
        x = first,
        useBytes = TRUE
      )
    },
    FUN.VALUE = logical(length = 1L),
    USE.NAMES = FALSE
  )
  sort(x = files[script | shebang])
}
