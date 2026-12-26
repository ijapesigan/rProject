.ConformRecord <- function(path,
                           topic,
                           changes,
                           reference) {
  # the records of ConformFix(): the log of the topic (made when missing;
  # a fix-up when it was pushed) gets a "Structure audit additions"
  # section with the files of the send; nothing is copied or sent
  logs <- file.path(path, ".setup", "logs")
  find <- function() {
    sort(
      x = list.files(
        path = logs,
        pattern = paste0("^[0-9]{4}-[0-9]{2}-[0-9]{2}-", topic, "\\.md$")
      ),
      decreasing = TRUE
    )
  }
  project <- .VerifyProject(path = path)
  existing <- find()
  pushed <- FALSE
  index <- FALSE
  if (length(x = existing) == 0L) {
    suppressMessages(
      expr = Log(
        path = path,
        topic = topic,
        summary = paste0("Structure audit (Conform): ", project)
      )
    )
    existing <- find()
    index <- TRUE
  } else if (.ConformPushed(path = path, log = existing[1])) {
    pushed <- TRUE
    index <- TRUE
    suppressMessages(
      expr = FixUp(
        path = path,
        topic = topic,
        summary = "Fix-up: structure audit (Conform)"
      )
    )
  }
  log <- existing[1]
  log_file <- file.path(logs, log)
  dots <- changes$new[
    startsWith(x = basename(path = changes$new), prefix = ".")
  ]
  section <- c(
    "",
    paste0("## Structure audit additions (", .LogDate(), ", Conform)"),
    "",
    paste0(
      "Added by `ConformFix()` after `Conform()` compared the project with ",
      "the template",
      ifelse(
        test = is.null(x = reference),
        yes = "",
        no = paste0(" and ", basename(path = reference))
      ),
      ":"
    ),
    if (length(x = changes$new) > 0L) {
      paste0("- new: ", changes$new)
    },
    if (length(x = changes$edited) > 0L) {
      paste0("- edited: ", changes$edited)
    },
    if (length(x = changes$overleaf) > 0L) {
      paste0("- delete in Overleaf: ", changes$overleaf)
    },
    if (length(x = changes$local) > 0L) {
      paste0("- local only (removed): ", changes$local)
    },
    if (length(x = dots) > 0L) {
      paste0(
        "- create `",
        dots,
        "` by hand in Overleaf (Overleaf drops dot-files)"
      )
    }
  )
  # the files of the send: the new files that are not linked and that make
  # does not write, the log, and the index when it got a row
  listed <- unique(
    x = c(
      changes$new[
        !.ConformLinked(file = changes$new) &
          .SendSet(path = path, files = changes$new)
      ],
      changes$edited,
      file.path(".setup", "logs", log),
      if (index) {
        file.path(".setup", "logs", "index.md")
      }
    )
  )
  # linked files are refreshed, not sent
  linked <- changes$new[.ConformLinked(file = changes$new)]
  .ConformLogFill(log_file = log_file, changes = changes, listed = listed)
  section <- c(
    section,
    "",
    "### Files in this change set",
    .LogItem(x = listed),
    if (length(x = linked) > 0L) {
      paste0("- refresh the link: ", linked)
    }
  )
  cat(
    paste0(paste(section, collapse = "\n"), "\n"),
    file = log_file,
    append = TRUE
  )
  list(log = log_file, pushed = pushed)
}
