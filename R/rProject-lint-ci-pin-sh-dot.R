.LintCiPinSh <- function(path) {
  # the "Shell Check" workflow and the image run the same ShellCheck: the
  # action's `version:` input is the version of the image's `shellcheck`
  # (without the input the action takes the newest, which finds what the
  # local check cannot). Nothing to compare in an image without shellcheck.
  file <- ".github/workflows/shellcheck.yml"
  shellcheck <- Sys.which(names = "shellcheck")
  if (!file.exists(file.path(path, file)) || !nzchar(x = shellcheck)) {
    NULL
  } else {
    lines <- readLines(con = file.path(path, file), warn = FALSE)
    image <- suppressWarnings(
      expr = system2(
        command = shellcheck,
        args = "--version",
        stdout = TRUE,
        stderr = FALSE
      )
    )
    image <- sub(
      pattern = "^version: *v?",
      replacement = "",
      x = grep(pattern = "^version:", x = image, value = TRUE)[1L]
    )
    hit <- grep(pattern = "^\\s*version:\\s*\\S+", x = lines)[1L]
    uses <- grep(pattern = "\\buses:\\s*ludeeus/action-shellcheck@", x = lines)
    if (length(x = uses) == 0L || is.na(x = image)) {
      NULL
    } else if (is.na(x = hit)) {
      .LintRow(
        file = file,
        line = uses[1L],
        rule = "ci-pin",
        message = paste0(
          "no `version:` (the newest ShellCheck); the image has ",
          image
        )
      )
    } else {
      pinned <- sub(
        pattern = "^\\s*version:\\s*[\"']?v?([^\"' ]+)[\"']?\\s*$",
        replacement = "\\1",
        x = lines[hit]
      )
      .LintRow(
        file = rep_len(x = file, length.out = sum(pinned != image)),
        line = rep_len(x = hit, length.out = sum(pinned != image)),
        rule = "ci-pin",
        message = paste0(
          "ShellCheck ",
          pinned,
          " in the workflow, ",
          image,
          " in the image"
        )
      )
    }
  }
}
