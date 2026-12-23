.TestRun <- function(path,
                     files,
                     parts = 4L,
                     installed = FALSE) {
  # the parts at the same time, each its own R process; then the summary
  started <- Sys.time()
  cache <- file.path(
    tools::R_user_dir(package = "rProject", which = "cache"),
    paste0(basename(path = path), "-test-times.tsv")
  )
  groups <- .TestParts(
    files = files,
    times = .TestTimes(file = cache),
    parts = parts
  )
  work <- tempfile(pattern = "test-parts")
  dir.create(path = work)
  on.exit(expr = unlink(x = work, recursive = TRUE), add = TRUE)
  lib <- NULL
  if (installed) {
    lib <- file.path(work, "library")
    dir.create(path = lib)
    utils::install.packages(
      pkgs = path,
      lib = lib,
      repos = NULL,
      type = "source",
      quiet = TRUE
    )
  }
  scripts <- vapply(
    X = seq_along(along.with = groups),
    FUN = function(i) {
      .TestScript(
        path = path,
        files = groups[[i]],
        output = file.path(work, paste0("part-", i)),
        lib = lib
      )
    },
    FUN.VALUE = character(length = 1)
  )
  rscript <- file.path(R.home(component = "bin"), "Rscript")
  cores <- ifelse(
    test = .Platform$OS.type == "windows",
    yes = 1L,
    no = length(x = scripts)
  )
  parallel::mclapply(
    X = scripts,
    FUN = function(script) {
      system2(
        command = rscript,
        args = shQuote(string = script),
        stdout = sub(pattern = "\\.R$", replacement = ".log", x = script),
        stderr = sub(pattern = "\\.R$", replacement = ".log", x = script)
      )
    },
    mc.cores = cores
  )
  results <- .TestSummary(
    outputs = sub(pattern = "\\.R$", replacement = ".Rds", x = scripts),
    seconds = as.numeric(
      x = difftime(time1 = Sys.time(), time2 = started, units = "secs")
    ),
    files = length(x = files)
  )
  .TestTimes(file = cache, results = results)
  problems <- attr(x = results, which = "problems")
  if (length(x = problems) > 0L) {
    stop(
      paste0(
        "\n\n",
        attr(x = results, which = "summary"),
        "\n",
        paste0("- ", problems, collapse = "\n"),
        "\n\n"
      ),
      call. = FALSE
    )
  }
  message(paste0("\n\n", attr(x = results, which = "summary"), "\n\n"))
  results
}
