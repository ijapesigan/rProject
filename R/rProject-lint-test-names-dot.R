.LintTestNames <- function(path, name) {
  # the accepted test file names of an exported function: first the stem of
  # the R file that defines it (R/<pkg>-<stem>.R to test-<pkg>-<stem>.R),
  # then the function name in kebab case (.LintKebab()), which garbles
  # acronyms (SimSSMVARFixed to sim-ssmvar-fixed)
  pkg <- .LintPkg(path = path)
  kebab <- paste0("test-", pkg, "-", .LintKebab(x = name), ".R")
  r_files <- list.files(
    path = file.path(path, "R"),
    pattern = paste0("^", pkg, "-.*\\.R$"),
    full.names = TRUE
  )
  defines <- vapply(
    X = r_files,
    FUN = function(file) {
      lines <- readLines(con = file, warn = FALSE)
      any(
        startsWith(x = lines, prefix = paste0(name, " <- function")) |
          startsWith(x = lines, prefix = paste0(name, " <-function"))
      )
    },
    FUN.VALUE = logical(length = 1)
  )
  stems <- character(length = 0)
  if (any(defines)) {
    stems <- paste0("test-", basename(path = r_files[defines]))
  }
  unique(x = c(stems, kebab))
}
