.VerifyLogFiles <- function(log_file,
                            project,
                            subject = NULL) {
  lines <- readLines(
    con = log_file,
    warn = FALSE
  )
  heading <- regexpr(pattern = "^#+", text = lines)
  level <- ifelse(
    test = heading > 0,
    yes = attr(x = heading, which = "match.length"),
    no = 0L
  )
  title <- trimws(x = sub(pattern = "^#+", replacement = "", x = lines))
  starts <- which(
    x = level > 0 & grepl(pattern = .LogHeading(), x = title)
  )
  if (!is.null(x = subject)) {
    scope <- .VerifyLogScope(
      lines = lines,
      level = level,
      title = title,
      subject = subject
    )
    if (!is.null(x = scope)) {
      starts <- scope
    }
  }
  labels_file <- c(
    "new", "edited", "edit", "changed", "updated", "upload",
    "delete", "deleted", "remove", "removed"
  )
  labels <- c(
    labels_file,
    "records", "record", "spec", "image", "template", "note", "notes",
    "generated", "see", "also", "log", "logs"
  )
  # an empty list: "- none" or "- (none)", the whole bullet
  empty <- "^- +([a-z]+: *)?(none|\\(none\\))\\.? *$"
  # the first word, or a whole name in backticks (it may hold spaces)
  first <- function(x) {
    if (grepl(pattern = "^`[^`]+`", x = x)) {
      sub(pattern = "^`([^`]+)`.*$", replacement = "\\1", x = x)
    } else {
      strsplit(x = x, split = " ", fixed = TRUE)[[1]][1]
    }
  }
  file <- character(length = 0)
  action <- character(length = 0)
  for (start in starts) {
    # a suffix such as ": dotfiles" names the project the section is for
    suffix <- sub(
      pattern = paste0("^.*", .LogHeading(), ":?"),
      replacement = "",
      x = title[start]
    )
    suffix <- trimws(
      x = sub(pattern = "\\(.*\\)", replacement = "", x = suffix)
    )
    keep <- !nzchar(x = suffix) ||
      grepl(
        pattern = tolower(x = suffix),
        x = tolower(x = project),
        fixed = TRUE
      )
    after <- which(x = level > 0 & level <= level[start])
    end <- c(after[after > start], length(x = lines) + 1L)[1] - 1L
    current <- "send"
    if (keep && end > start) {
      for (i in seq(from = start + 1L, to = end)) {
        if (level[i] > 0) {
          current <- ifelse(
            test = grepl(pattern = "Delete", x = title[i]),
            yes = "delete",
            no = ifelse(
              test = grepl(
                pattern = "Generated|do not upload|not sent",
                x = title[i],
                ignore.case = TRUE
              ),
              yes = "skip",
              no = "send"
            )
          )
        } else if (
          grepl(pattern = "^- ", x = lines[i]) &&
            !grepl(pattern = empty, x = lines[i], ignore.case = TRUE)
        ) {
          bullet <- sub(pattern = "^- ", replacement = "", x = lines[i])
          item <- first(x = bullet)
          item_action <- current
          # a label such as "Delete:" or "New:" names the action of the
          # next token; other labels ("Records:", "Spec:") name no file
          label <- tolower(x = sub(pattern = ":$", replacement = "", x = item))
          if (grepl(pattern = ":$", x = item) && label %in% labels) {
            item <- if (label %in% labels_file) {
              first(x = sub(pattern = "^[^ ]+ *", replacement = "", x = bullet))
            } else {
              NA_character_
            }
            if (label %in% c("delete", "deleted", "remove", "removed")) {
              item_action <- "delete"
            }
          }
          item <- gsub(pattern = "`|:$|,$|/$", replacement = "", x = item)
          if (
            current != "skip" &&
              !is.na(x = item) &&
              (
                grepl(
                  pattern = "^[A-Za-z0-9._][A-Za-z0-9._/-]*$",
                  x = item
                ) ||
                  grepl(pattern = "^[A-Za-z0-9._].* .*$", x = item) &&
                    grepl(pattern = "[./]", x = item)
              )
          ) {
            file <- c(file, item)
            action <- c(action, item_action)
          }
        }
      }
    }
  }
  unique(
    x = data.frame(
      file = file,
      action = action,
      stringsAsFactors = FALSE
    )
  )
}
