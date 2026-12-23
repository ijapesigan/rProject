.TestScript <- function(path,
                        files,
                        output,
                        lib = NULL) {
  # the R script of one part: it runs its files and saves the results
  escaped <- gsub(pattern = "([.+])", replacement = "\\\\\\1", x = files)
  regex <- paste0("^(", paste0(escaped, collapse = "|"), ")$")
  if (is.null(x = lib)) {
    run <- c(
      "results <- devtools::test(",
      paste0("  pkg = ", deparse(expr = path), ","),
      paste0("  filter = ", deparse(expr = regex), ","),
      "  reporter = \"silent\",",
      "  stop_on_failure = FALSE",
      ")"
    )
  } else {
    package <- unname(
      obj = read.dcf(
        file = file.path(path, "DESCRIPTION"),
        fields = "Package"
      )[1, 1]
    )
    run <- c(
      "Sys.setenv(NOT_CRAN = \"true\")",
      paste0(".libPaths(new = c(", deparse(expr = lib), ", .libPaths()))"),
      "results <- testthat::test_dir(",
      paste0(
        "  path = ",
        deparse(expr = file.path(path, "tests", "testthat")),
        ","
      ),
      paste0("  package = ", deparse(expr = package), ","),
      "  load_package = \"installed\",",
      paste0("  filter = ", deparse(expr = regex), ","),
      "  reporter = \"silent\",",
      "  stop_on_failure = FALSE",
      ")"
    )
  }
  script <- paste0(output, ".R")
  writeLines(
    text = c(
      paste0("setwd(dir = ", deparse(expr = path), ")"),
      run,
      "saveRDS(",
      "  object = as.data.frame(x = results),",
      paste0("  file = ", deparse(expr = paste0(output, ".Rds"))),
      ")"
    ),
    con = script
  )
  script
}
