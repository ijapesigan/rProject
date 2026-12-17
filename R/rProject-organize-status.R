#' The Open Items of an Organize Project
#'
#' Reads the tables of an organize project (type `"organize"` in
#' `.setup/scripts/project.R`): every `*.tsv` file in the project folder
#' whose first columns are `item`, `state`, `next`, and `updated`. A scope
#' adds its own columns after these; the extra columns are kept and not
#' printed. Prints the open items, one line each: those whose `state` is
#' not `done`, `closed`, `filed`, or `dropped`.
#'
#' @author Ivan Jacob Agaloos Pesigan
#'
#' @inheritParams LibPaths
#' @return Returns a data frame of the open items (`table`, `item`,
#'   `state`, `next`, `updated`), invisibly.
#' @examples
#' \dontrun{
#' OrganizeStatus(path = getwd())
#' }
#' @export
OrganizeStatus <- function(path) {
  base <- c("item", "state", "next", "updated")
  closed <- c("done", "closed", "filed", "dropped")
  files <- list.files(path = path, pattern = "\\.tsv$")
  items <- lapply(
    X = files,
    FUN = function(file) {
      table <- utils::read.delim(
        file = file.path(path, file),
        colClasses = "character",
        quote = "",
        check.names = FALSE
      )
      if (
        ncol(x = table) >= length(x = base) &&
          identical(
            x = names(x = table)[seq_along(along.with = base)],
            y = base
          )
      ) {
        table <- table[!(tolower(x = trimws(x = table$state)) %in% closed), ]
        data.frame(
          table = rep(x = file, times = nrow(x = table)),
          table[, base, drop = FALSE],
          check.names = FALSE
        )
      }
    }
  )
  items <- do.call(
    what = rbind,
    args = c(
      list(
        data.frame(
          table = character(length = 0L),
          item = character(length = 0L),
          state = character(length = 0L),
          `next` = character(length = 0L),
          updated = character(length = 0L),
          check.names = FALSE
        )
      ),
      items
    )
  )
  rownames(x = items) <- NULL
  message(
    paste0(
      "\n\n",
      ifelse(
        test = nrow(x = items) > 0L,
        yes = paste0(
          items$table,
          ": ",
          items$item,
          " [",
          items$state,
          "] ",
          items$`next`,
          ifelse(
            test = nzchar(x = items$updated),
            yes = paste0(" (", items$updated, ")"),
            no = ""
          ),
          collapse = "\n"
        ),
        no = "No open items."
      ),
      "\n\n"
    )
  )
  invisible(x = items)
}
