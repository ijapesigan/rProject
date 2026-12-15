#' File the Approved Rows of an Inbox Table
#'
#' Takes the table of [LibInbox()], as approved (and edited) by the user,
#' and files its rows:
#'
#' - `new` (with a DOI): [LibAdd()] writes the entry, with the row's key,
#'   and the full text is copied to
#'   `.setup/notes/<ext>/<repo>-<key>.<ext>`;
#' - `full text`: the full text is copied next to the existing entry.
#'
#' All other actions are left alone.
#' Nothing is overwritten, moved, or removed: the inbox keeps its files.
#' Each copy is compared with its source.
#' The repositories written to are formatted and checked.
#'
#' @author Ivan Jacob Agaloos Pesigan
#'
#' @inheritParams LibInbox
#' @inheritParams LibAdd
#' @param plan Character string or data frame.
#'   The table of [LibInbox()], or the file it wrote.
#' @param write Logical.
#'   If `FALSE` (the default), only say what would be done.
#' @return Returns a data frame with the columns
#'   `file`, `repository`, `key`, `status`, and `questions`, invisibly.
#' @examples
#' \dontrun{
#' LibInboxFile(path = "inbox", root = "...", plan = "inbox.tsv")
#' }
#' @export
LibInboxFile <- function(path,
                         root,
                         plan,
                         write = FALSE) {
  if (!is.data.frame(x = plan)) {
    plan <- utils::read.delim(
      file = plan,
      quote = "",
      colClasses = "character",
      na.strings = character(length = 0),
      fileEncoding = "UTF-8"
    )
  }
  rows <- plan[plan$action %in% c("new", "full text"), , drop = FALSE]
  results <- lapply(
    X = seq_len(length.out = nrow(x = rows)),
    FUN = function(i) {
      tryCatch(
        expr = .LibInboxApply(
          row = rows[i, ],
          path = path,
          root = root,
          write = write
        ),
        error = function(e) {
          .LibInboxResult(
            row = rows[i, ],
            status = paste("failed:", conditionMessage(c = e))
          )
        }
      )
    }
  )
  empty <- .LibInboxResult(
    row = data.frame(file = "", repository = "", key = ""),
    status = ""
  )[0, ]
  results <- do.call(what = rbind, args = c(list(empty), results))
  if (write) {
    done <- results$status %in% c("filed", "entry added, no full text copied")
    for (repo in unique(x = results$repository[done])) {
      LibFormat(path = file.path(root, repo), write = TRUE)
      LibCheck(path = file.path(root, repo), root = root)
    }
  }
  message(
    paste0(
      "\n\nLibInboxFile:\n",
      paste0(
        "- ",
        results$file,
        ": ",
        results$status,
        collapse = "\n"
      ),
      "\n\n"
    )
  )
  invisible(x = results)
}
