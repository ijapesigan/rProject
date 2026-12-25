.TemplateOnce <- function(path,
                          root,
                          check,
                          type = NULL) {
  # the test helper and the smoke test: written once, when missing, and the
  # project's after that; only in a package with unit tests
  tests <- file.path(path, "tests", "testthat")
  written <- character(length = 0L)
  if (dir.exists(
    paths = tests
  ) && file.exists(file.path(path, "DESCRIPTION"))) {
    pkg <- .LintPkg(path = path)
    sources <- c(helper = "helper-pkg.R", smoke = "test-pkg-smoke.R")
    targets <- c(
      helper = paste0("helper-", pkg, ".R"),
      smoke = paste0("test-", pkg, "-smoke.R")
    )
    for (key in names(x = sources)) {
      target <- file.path(tests, targets[[key]])
      if (!file.exists(target)) {
        written <- c(written, file.path("tests", "testthat", targets[[key]]))
        if (!check) {
          text <- readLines(
            con = file.path(root, "once", sources[[key]]),
            warn = FALSE
          )
          writeLines(
            text = gsub(
              pattern = "{{pkg}}",
              replacement = pkg,
              x = text,
              fixed = TRUE
            ),
            con = target
          )
        }
      }
    }
  }
  # the root .gitignore, for the types without a manifest row (man, talk):
  # the project's after that, since it may hold results back from the
  # public repository
  if (!file.exists(file.path(path, ".gitignore"))) {
    written <- c(written, ".gitignore")
    if (!check) {
      file.copy(
        from = file.path(root, "cran", "dot-gitignore"),
        to = file.path(path, ".gitignore")
      )
    }
  }
  # the Slurm script of .sim/ (make project, then make release or make all)
  # and its .gitignore, in every project type: each written once, when
  # missing (regular files in Overleaf, since the script runs before make;
  # a simulation keeps its own .gitignore); Conform() flags a make.sh that
  # differs
  # a simulation (a "man" project with .sim/README.md, the house mark of a
  # simulation) also gets the mover (sim-move.sh), its Slurm job
  # (sim-move-job.sh), and the split of a packed block for an upload
  # (sim-split.sh): Conform() flags a copy that differs (sim-move); a "man"
  # project that is not a simulation gets none of the three
  sim <- file.path(path, ".sim")
  once <- c("make.sh" = "sim-make.sh", ".gitignore" = "sim-gitignore")
  if (
    identical(x = type, y = "man") &&
      file.exists(file.path(sim, "README.md"))
  ) {
    once <- c(
      once,
      "sim-move.sh" = "sim-move.sh",
      "sim-move-job.sh" = "sim-move-job.sh",
      "sim-split.sh" = "sim-split.sh"
    )
  }
  for (file in names(x = once)) {
    if (!file.exists(file.path(sim, file))) {
      written <- c(written, file.path(".sim", file))
      if (!check) {
        dir.create(path = sim, showWarnings = FALSE)
        file.copy(
          from = file.path(root, "once", once[[file]]),
          to = file.path(sim, file)
        )
        if (endsWith(x = file, suffix = ".sh")) {
          Sys.chmod(paths = file.path(sim, file), mode = "0755")
        }
      }
    }
  }
  written
}
