#' Lint Project
#'
#' Runs `lintr` on the R code, then the house checks of the style guides,
#' and prints one table of findings: file, line, rule, message, and level.
#' The R and C++ checks are warnings until a project sets
#' `lint_error <- TRUE` in `.setup/scripts/project.R`: then they stop
#' `make lint`. The LaTeX and Markdown checks are always warnings. Talks
#' (project type `talk`) run the rules kept in talks only.
#' Where the public CI lints (project types `cran`, `rProject`, `man`, and
#' `talk`), any `lintr` finding stops `make lint`, as it fails the CI job;
#' findings in locked copies of another library are only counted.
#' `LINTR_ERROR_ON_LINT=false` switches this off.
#' `lintr` reads the package's functions in its installed copy: when that
#' copy lacks one that `R/` defines, a message names `make installlint`
#' (`make build` and `make all` run it before the lint).
#'
#' @author Ivan Jacob Agaloos Pesigan
#'
#' @inheritParams LibPaths
#' @return Returns the `lints` object of `lintr`, invisibly with the house
#'   findings as the data frame in its `house` attribute.
#'
#' @examples
#' \dontrun{
#' Lint(path = getwd())
#' }
#'
#' @return Called for its side effects; the value is not meaningful.
#' @examples
#' \dontrun{
#' Lint(path = getwd())
#' }
#' @export
Lint <- function(path) {
  lib <- LibPaths(path = path)
  installed <- utils::installed.packages()
  pkg_installed <- installed[, "Package"]
  if (!("lintr" %in% pkg_installed)) {
    utils::install.packages(
      pkgs = "lintr",
      repos = c(REPO_NAME = PkgRepo(path = path)),
      lib = lib,
      quiet = TRUE
    )
  }
  .LintInstalled(path = path)
  linters <- lintr::linters_with_defaults(
    lintr::object_name_linter(
      styles = c(
        "CamelCase",
        "snake_case",
        "symbols"
      )
    )
  )
  # the files to skip, as full paths: lintr (3.4.0) fails on an excluded
  # folder that holds no R files
  exclusions <- c(
    unlist(
      x = lapply(
        X = file.path(path, c("renv", "packrat", ".library", ".verify")),
        FUN = list.files,
        pattern = "\\.(r|rmd|qmd|rnw|rhtml|rrst|rtex|rtxt)$",
        ignore.case = TRUE,
        all.files = TRUE,
        recursive = TRUE,
        full.names = TRUE
      )
    ),
    file.path(path, "R", "RcppExports.R")
  )
  exclusions <- exclusions[file.exists(exclusions)]
  # .Rtex chunk options (`% #| label = ...`): lintr (3.4.0) counts the `%`
  # as indentation; every other linter still checks the .Rtex files
  rtex <- list.files(
    path = path,
    pattern = "\\.Rtex$",
    recursive = TRUE,
    full.names = TRUE
  )
  # texHelper helpers call each other but are not a package: object_usage_linter
  # cannot see them. The template's smoke test has a {{pkg}} placeholder.
  tex_tools <- list.files(
    path = path,
    pattern = "^texHelper-.*\\.R$",
    recursive = TRUE,
    all.files = TRUE,
    full.names = TRUE
  )
  smoke <- file.path(path, "inst", "template", "once", "test-pkg-smoke.R")
  smoke <- smoke[file.exists(smoke)]
  exclusions <- c(
    as.list(x = exclusions),
    stats::setNames(
      object = rep(
        x = list(list(indentation_linter = Inf)),
        times = length(x = rtex)
      ),
      nm = rtex
    ),
    stats::setNames(
      object = rep(
        x = list(list(object_usage_linter = Inf)),
        times = length(x = tex_tools)
      ),
      nm = tex_tools
    ),
    stats::setNames(
      object = rep(
        x = list(list(commented_code_linter = Inf)),
        times = length(x = smoke)
      ),
      nm = smoke
    )
  )
  # no try(): an error in lintr stops make lint
  if (length(x = exclusions) == 0L) {
    lints <- lintr::lint_dir(
      path = path,
      linters = linters
    )
  } else {
    lints <- lintr::lint_dir(
      path = path,
      linters = linters,
      exclusions = exclusions
    )
  }
  # lib-* projects: check the entries too (reported, not an error)
  project <- .VerifyProject(path = path)
  if (grepl(pattern = "^lib-[0-9]{4}-[0-9]{4}-[a-z]+$", x = project)) {
    print(x = LibCheck(path = path))
  }
  type <- .TemplateType(path = path)
  house <- .LintHouse(path = path, type = type)
  .LintReport(rows = house)
  attr(x = lints, which = "house") <- house
  errors <- sum(house$level == "error")
  if (errors > 0L) {
    print(x = lints)
    stop(errors, " house checks failed (see the table above).", call. = FALSE)
  }
  # the public CI fails on any lintr finding: so does make lint
  # (locked copies of another library are counted, not stopped on)
  .LintGate(
    lints = lints,
    type = .TemplateTypeGuess(path = path),
    path = path
  )
  lints
}
