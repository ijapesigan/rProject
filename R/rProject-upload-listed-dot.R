.UploadListed <- function(path,
                          topic,
                          fixup) {
  # the newest log for topic: its lines, the subject of the commit message,
  # the files listed as new or edited (without the template files that make
  # writes), and the deletions; shared by Upload() and Send()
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
  subject <- .UploadSubject(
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
  files <- listed$file[listed$action == "upload"]
  delete <- listed$file[listed$action == "delete"]
  files <- files[!grepl(pattern = "^TODO$", x = files)]
  allowed <- .UploadSet(path = path, files = files)
  if (any(!allowed)) {
    message(
      paste0(
        "\n\nWritten by make project, not uploaded: ",
        paste(files[!allowed], collapse = ", "),
        "\n"
      )
    )
  }
  files <- files[allowed]
  .UploadLineLength(
    path = path,
    files = files,
    type = .TemplateTypeGuess(path = path)
  )
  list(
    log_file = log_file,
    lines = lines,
    subject = subject,
    project = project,
    files = files,
    delete = delete
  )
}
