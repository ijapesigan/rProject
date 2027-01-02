.SendListed <- function(path,
                        topic,
                        fixup,
                        private = file.path(path, ".verify")) {
  # the newest log for topic: its lines, the subject of the commit message,
  # the files listed as new or edited (without the template files that make
  # writes), and the deletions; for Send()
  logs <- file.path(path, ".setup", "logs")
  existing <- sort(
    x = list.files(
      path = logs,
      pattern = paste0("^[0-9]{4}-[0-9]{2}-[0-9]{2}-", topic, "\\.md$")
    ),
    decreasing = TRUE
  )
  if (length(x = existing) == 0L) {
    stop(
      paste0("\n\nNo log for topic \"", topic, "\" in ", logs, ".\n\n"),
      call. = FALSE
    )
  }
  log_file <- file.path(logs, existing[1])
  lines <- readLines(
    con = log_file,
    warn = FALSE
  )
  subject <- .SendSubject(
    lines = lines,
    fixup = fixup
  )
  if (is.na(x = subject)) {
    stop(
      paste0(
        "\n\n",
        log_file,
        " has no ",
        ifelse(test = fixup, yes = "fix-up", no = "commit message"),
        " block.\n\n"
      ),
      call. = FALSE
    )
  }
  project <- .VerifyProject(path = path)
  listed <- .VerifyLogFiles(
    log_file = log_file,
    project = project,
    subject = subject
  )
  files <- listed$file[listed$action == "send"]
  delete <- listed$file[listed$action == "delete"]
  files <- files[!grepl(pattern = "^TODO$", x = files)]
  allowed <- .SendSet(path = path, files = files)
  if (any(!allowed)) {
    message(
      paste0(
        "\n\nWritten by make project, not sent: ",
        paste(files[!allowed], collapse = ", "),
        "\n"
      )
    )
  }
  files <- files[allowed]
  # a log that an older rProject wrote may list run output
  output <- .RunOutput(files = files, private = private)
  if (any(output)) {
    message(
      paste0(
        "\n\nRun output of simulations, not sent: ",
        sum(output),
        " listed file(s) in .sim/output/ or .sim/logs/\n"
      )
    )
  }
  files <- files[!output]
  list(
    log_file = log_file,
    lines = lines,
    subject = subject,
    project = project,
    files = files,
    delete = delete
  )
}
