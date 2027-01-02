.LogCount <- function(new,
                      edited,
                      delete,
                      fixup = FALSE) {
  # the number of files listed, by folder (two levels), and a warning for a
  # list that is unusually long: 2.5% of the change sets and 2.4% of the
  # fix-ups pushed until 2026-12-28 are above these limits
  limit <- ifelse(test = fixup, yes = 50L, no = 100L)
  files <- c(new, edited, delete)
  total <- length(x = files)
  folder <- sub(
    pattern = "^(([^/]+/){1,2}).*$",
    replacement = "\\1",
    x = files
  )
  folder[!grepl(pattern = "/", x = files, fixed = TRUE)] <- "(top)"
  count <- sort(x = table(folder), decreasing = TRUE)
  shown <- utils::head(x = count, n = 10L)
  more <- length(x = count) - length(x = shown)
  message(
    paste0(
      "\n",
      total,
      " files listed: ",
      length(x = new),
      " new, ",
      length(x = edited),
      " edited, ",
      length(x = delete),
      " deleted\n  ",
      paste(names(x = shown), shown, collapse = ", "),
      ifelse(
        test = more > 0L,
        yes = paste0(", and ", more, " more folders"),
        no = ""
      )
    )
  )
  if (total > limit) {
    warning(
      paste0(
        "A long list: ",
        total,
        " files (more than ",
        limit,
        "), most in ",
        names(x = count)[1],
        " (",
        count[[1]],
        "). Read the list in the log before the send."
      ),
      call. = FALSE
    )
  }
  invisible(x = total)
}
