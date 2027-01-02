#' Create or Update a Change-Set Log
#'
#' Creates `.setup/logs/YYYY-MM-DD-<topic>.md`,
#' the log for one change set (one Overleaf push),
#' and adds a pending row to `.setup/logs/index.md`.
#' The log has the commit message skeleton,
#' a "Pushes" table,
#' and the list of files to update in Overleaf.
#'
#' The file lists come from comparing the project
#' with a clone of the private repository
#' (by default `.verify`, kept by `.setup/scripts/verify.sh`),
#' using the same rules as [Verify()].
#' Without a clone, the lists hold `TODO`.
#' The run output of simulations (`.sim/output/`, `.sim/logs/`)
#' is not listed, unless the private repository has the file.
#' A new file in `.setup/data-private/` has a heading of its own
#' and is not sent until its line is moved under "New".
#' The number of files listed is printed by folder,
#' with a warning when the list is unusually long
#' (more than 100 files, or 50 for a fix-up).
#'
#' @author Ivan Jacob Agaloos Pesigan
#'
#' @inheritParams Spec
#' @inheritParams Verify
#' @param summary Character string.
#'   First line of the commit message.
#' @param update Logical.
#'   If `TRUE`, refresh only the file lists of the newest existing log
#'   for `topic`.
#' @return Returns the path of the log invisibly.
#' @examples
#' \dontrun{
#' Log(path = getwd(), topic = "my-topic")
#' }
#' @export
Log <- function(path,
                topic,
                summary = topic,
                private = file.path(path, ".verify"),
                update = FALSE) {
  if (!nzchar(x = summary)) {
    summary <- topic
  }
  logs <- file.path(path, ".setup", "logs")
  dir.create(
    path = logs,
    showWarnings = FALSE,
    recursive = TRUE
  )
  existing <- sort(
    x = list.files(
      path = logs,
      pattern = paste0("^[0-9]{4}-[0-9]{2}-[0-9]{2}-", topic, "\\.md$")
    ),
    decreasing = TRUE
  )
  if (update) {
    if (length(x = existing) == 0L) {
      stop(
        paste0("\n\nNo log for topic \"", topic, "\" in ", logs, ".\n\n"),
        call. = FALSE
      )
    }
    log <- existing[1]
  } else {
    log <- paste0(.LogDate(), "-", topic, ".md")
  }
  log_file <- file.path(logs, log)
  if (!update && file.exists(log_file)) {
    stop(
      paste0(
        "\n\n",
        log_file,
        " already exists. Use `update = TRUE`.\n\n"
      ),
      call. = FALSE
    )
  }
  if (!dir.exists(paths = file.path(private, ".git"))) {
    private <- NULL
  }
  # an update keeps the deletions, and the new files of
  # .setup/data-private/, that the log already confirms
  confirmed <- character(length = 0L)
  data <- character(length = 0L)
  if (update && file.exists(log_file)) {
    listed <- .VerifyLogFiles(
      log_file = log_file,
      project = basename(path = path)
    )
    confirmed <- listed$file[listed$action == "delete"]
    data <- listed$file[listed$action == "send"]
  }
  section <- .LogSection(
    path = path,
    private = private,
    log = log,
    confirmed = confirmed,
    data = data
  )
  if (!update) {
    .LogIndex(
      path = path,
      log = log,
      summary = summary
    )
  }
  if (update) {
    lines <- readLines(
      con = log_file,
      warn = FALSE
    )
    start <- which(
      x = grepl(pattern = paste0("^## ", .LogHeading(), "$"), x = lines)
    )[1]
    if (is.na(x = start)) {
      stop(
        paste0(
          "\n\n",
          log_file,
          " has no \"## Files in this change set\" section.\n\n"
        ),
        call. = FALSE
      )
    }
    after <- which(x = grepl(pattern = "^## ", x = lines))
    end <- c(after[after > start], length(x = lines) + 1L)[1]
    lines <- c(
      lines[seq_len(length.out = start - 1L)],
      section,
      lines[seq(from = end, length.out = length(x = lines) - end + 1L)]
    )
  } else {
    lines <- .LogTemplate(
      path = path,
      log = log,
      topic = topic,
      summary = summary,
      section = section
    )
  }
  writeLines(
    text = lines,
    con = log_file
  )
  message(
    paste0(
      "\n\n",
      ifelse(test = update, yes = "Updated ", no = "Created "),
      log_file,
      ifelse(
        test = is.null(x = private),
        yes = "\nNo clone of the private repository: file lists are TODO.",
        no = ""
      ),
      "\n\n"
    )
  )
  invisible(x = log_file)
}
