#' Stop on Lint Findings
#'
#' The public CI runs `lintr` with `LINTR_ERROR_ON_LINT: true`:
#' any finding fails the job.
#' `Lint()` only printed the findings,
#' so `make lint`, `make all`, and `make auto` passed
#' and the failure showed up on GitHub after the release.
#' This gate stops `Lint()` on every `lintr` finding
#' in a project whose public CI lints (types `cran` and `rProject`,
#' which include the source libraries, and `man` and `talk`).
#' `lints` comes from the linters and the exclusions of the CI workflow
#' (`Lint()` builds both), so generated files (`R/RcppExports.R`)
#' and lines with `# nolint` never reach the gate.
#' Findings in locked copies of another library (`.LintLocked()`)
#' do not stop: they are fixed in the parent library,
#' and are counted in one line.
#' Findings of `object_usage_linter` do not stop while the installed
#' package is not the project's version (`.LintGateStale()`):
#' they are about the old code, and are counted in one line.
#' `LINTR_ERROR_ON_LINT=false` switches the gate off.
#'
#' @author Ivan Jacob Agaloos Pesigan
#'
#' @param lints Output of `lintr::lint_dir()`.
#' @param type Character string or `NULL`. The template type.
#' @param path Character string or `NULL`. The project folder,
#'   to recognize the locked copies; `NULL` exempts no file.
#' @param n Positive integer. The number of findings to list.
#'
#' @return Returns `lints`, invisibly, or stops.
#'
#' @family Lint Functions
#' @keywords rProject lint internal
#' @noRd
.LintGate <- function(lints,
                      type,
                      path = NULL,
                      n = 20L) {
  off <- identical(
    x = tolower(
      x = Sys.getenv(
        x = "LINTR_ERROR_ON_LINT",
        unset = "true"
      )
    ),
    y = "false"
  )
  package <- !is.null(x = type) &&
    type %in% c("cran", "rProject", "man", "talk")
  if (package && !off && length(x = lints) > 0L) {
    found <- unclass(x = lints)
    files <- unname(
      obj = vapply(
        X = found,
        FUN = function(lint) {
          as.character(x = lint$filename)[1L]
        },
        FUN.VALUE = character(length = 1L)
      )
    )
    locked <- rep(x = FALSE, times = length(x = files))
    if (!is.null(x = path)) {
      # lintr gives paths relative to the folder it lints; strip the
      # folder when it does not
      root <- paste0(sub(pattern = "/+$", replacement = "", x = path), "/")
      inside <- startsWith(x = files, prefix = root)
      files[inside] <- substring(
        text = files[inside],
        first = nchar(x = root) + 1L
      )
      files <- sub(pattern = "^\\./", replacement = "", x = files)
      locked <- .LintLocked(path = path, files = files)
    }
    note <- ""
    if (any(locked)) {
      note <- paste0(
        sum(locked),
        " lint finding(s) in ",
        length(x = unique(x = files[locked])),
        " locked copy file(s) not counted",
        " (fix them in the parent library; the public CI still sees them)."
      )
    }
    # object_usage_linter reads the installed package: when it is not the
    # project's version, its findings are about the old code
    usage <- rep(x = FALSE, times = length(x = files))
    if (.LintGateStale(path = path)) {
      usage <- !locked & vapply(
        X = found,
        FUN = function(lint) {
          identical(
            x = as.character(x = lint$linter)[1L],
            y = "object_usage_linter"
          )
        },
        FUN.VALUE = logical(length = 1L)
      )
    }
    if (any(usage)) {
      note <- paste0(
        note,
        ifelse(test = nzchar(x = note), yes = "\n", no = ""),
        sum(usage),
        " object_usage_linter finding(s) not counted: the installed",
        " package is not the project's version (install it, then lint",
        " again; the public CI installs it first)."
      )
    }
    found <- found[!(locked | usage)]
    files <- files[!(locked | usage)]
    if (length(x = found) > 0L) {
      # grouped by file, in the order lintr found the files
      groups <- unique(x = files)
      index <- order(match(x = files, table = groups))
      shown <- utils::head(x = index, n = n)
      rows <- unlist(
        x = lapply(
          X = unique(x = files[shown]),
          FUN = function(file) {
            c(
              paste0(file, " (", sum(files == file), ")"),
              vapply(
                X = found[shown[files[shown] == file]],
                FUN = function(lint) {
                  paste0(
                    "  ",
                    lint$line_number,
                    ":",
                    lint$column_number,
                    " [",
                    lint$linter,
                    "] ",
                    lint$message
                  )
                },
                FUN.VALUE = character(length = 1L)
              )
            )
          }
        )
      )
      more <- length(x = found) - length(x = shown)
      stop(
        paste0(
          "\n\n",
          length(x = found),
          " lint finding(s) in ",
          length(x = groups),
          " file(s); the public CI fails on any finding.\n",
          paste(rows, collapse = "\n"),
          ifelse(
            test = more > 0L,
            yes = paste0("\n... and ", more, " more"),
            no = ""
          ),
          ifelse(
            test = nzchar(x = note),
            yes = paste0("\n", note),
            no = ""
          ),
          # the directive is cut in two: lintr would read it as one
          "\n\nFix them, or add `# ",
          "nolint: <linter>. Reason: <why>.`",
          " (LINTR_ERROR_ON_LINT=false skips this check).\n\n"
        ),
        call. = FALSE
      )
    }
    if (nzchar(x = note)) {
      message(note)
    }
  }
  invisible(x = lints)
}
