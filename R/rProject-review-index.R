#' List the Peer Reviews
#'
#' Reads `.setup/review/review.dcf` of each project of type `"review"` in the
#' work folder and writes one row per review to `<work>/Review-index.md`,
#' the open reviews first (by due date). Only that file is read: never the
#' manuscript. The table is written between two marker lines; the rest of
#' the file (the user's own notes) is kept. The index is local only, as the
#' reviews are.
#'
#' @author Ivan Jacob Agaloos Pesigan
#'
#' @param work Character string.
#'   The folder that holds the projects.
#' @return Returns the table as a data frame, invisibly.
#' @examples
#' \dontrun{
#' ReviewIndex(work = dirname(path = getwd()))
#' }
#' @export
ReviewIndex <- function(work) {
  fields <- c("Venue", "Status", "Round", "Due", "Submitted", "Next")
  dirs <- list.dirs(path = work, recursive = FALSE)
  dirs <- dirs[file.exists(file.path(dirs, ".setup", "review", "review.dcf"))]
  rows <- lapply(
    X = dirs,
    FUN = function(dir) {
      dcf <- read.dcf(
        file = file.path(dir, ".setup", "review", "review.dcf"),
        fields = fields
      )
      dcf[is.na(x = dcf)] <- ""
      data.frame(
        Folder = basename(path = dir),
        as.data.frame(x = dcf[1, , drop = FALSE])
      )
    }
  )
  index <- do.call(
    what = rbind,
    args = c(
      list(
        data.frame(
          Folder = character(length = 0L),
          Venue = character(length = 0L),
          Status = character(length = 0L),
          Round = character(length = 0L),
          Due = character(length = 0L),
          Submitted = character(length = 0L),
          Next = character(length = 0L)
        )
      ),
      rows
    )
  )
  closed <- tolower(x = index$Status) %in% c("done", "declined")
  # an open review without a due date comes after those that have one
  due <- ifelse(test = nzchar(x = index$Due), yes = index$Due, no = "9999")
  index <- index[order(closed, due, index$Folder), ]
  rownames(x = index) <- NULL
  cells <- vapply(
    X = index,
    FUN = gsub,
    FUN.VALUE = character(length = nrow(x = index)),
    pattern = "[|\n]",
    replacement = " "
  )
  cells <- matrix(data = cells, ncol = ncol(x = index))
  markers <- c("<!-- reviews: start -->", "<!-- reviews: end -->")
  text <- c(
    markers[1],
    paste0("| ", paste(names(x = index), collapse = " | "), " |"),
    paste0("|", strrep(x = "---|", times = ncol(x = index))),
    apply(
      X = cells,
      MARGIN = 1,
      FUN = function(x) {
        paste0("| ", paste(x, collapse = " | "), " |")
      }
    ),
    markers[2]
  )
  file <- file.path(work, "Review-index.md")
  old <- "# Peer reviews"
  if (file.exists(file)) {
    old <- readLines(con = file, warn = FALSE)
  }
  start <- match(x = markers[1], table = old)
  end <- match(x = markers[2], table = old)
  if (is.na(x = start) || is.na(x = end) || end < start) {
    new <- c(old, "", text)
  } else {
    new <- c(
      old[seq_len(length.out = start - 1L)],
      text,
      old[-seq_len(length.out = end)]
    )
  }
  writeLines(text = unlist(x = new), con = file)
  message(
    paste0(
      "\n\n",
      nrow(x = index),
      " reviews (",
      sum(!closed),
      " open) in ",
      file,
      "\n\n"
    )
  )
  invisible(x = index)
}
