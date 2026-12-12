#' List the Edits in a Returned Word Copy (`make wordpull`)
#'
#' Reads a Word copy made by [LatexWord()] that a co-author edited, and
#' writes the edits as a Markdown list: each insertion, deletion, and
#' comment with its author, in its paragraph, and then the edits made
#' without Track Changes (the text against the copy that was sent: the
#' closest one in `versions/`). The edits are then ported into the source by
#' hand, as `\added`, `\deleted`, `\replaced`, and `\comment`; the Word file
#' is never converted back.
#'
#' An edit in a table or to a number is flagged, since R may write it: change
#' it in the R code. Edits to formatting and images, and replies to
#' comments, are not listed. Nor are the comments that came from the notes
#' for the co-authors ([LatexWord()]): those in the copy that was sent, or
#' with the author and text of a note in the clean copy.
#'
#' @author Ivan Jacob Agaloos Pesigan
#'
#' @param path Path to the project root.
#' @param file Character string.
#'   The document (`<stem>`, `<stem>.Rtex`, or `<stem>.tex`).
#' @param docx Character string.
#'   Path to the returned Word file.
#' @return Returns the path of the list
#'   (`.setup/latex/clean/<stem>-word/incoming-<name>.md`) invisibly.
#' @examples
#' \dontrun{
#' WordPull(
#'   path = getwd(),
#'   file = "manuscript",
#'   docx = "manuscript-edited.docx"
#' )
#' }
#' @export
WordPull <- function(path,
                     file,
                     docx) {
  path <- normalizePath(path = path)
  stem <- .ShareStem(file = file)
  if (length(x = docx) != 1L || !file.exists(docx)) {
    stop(
      paste0("\n\nNo Word file: ", docx, ". Use DOCX=<file>.\n\n"),
      call. = FALSE
    )
  }
  out <- file.path(
    path,
    ".setup",
    "latex",
    "clean",
    paste0(stem, "-word")
  )
  dir.create(path = out, showWarnings = FALSE, recursive = TRUE)
  flag <- function(x,
                   table) {
    ifelse(
      test = table | grepl(pattern = "[0-9]", x = x),
      yes = " **(number or table: R may write it)**",
      no = ""
    )
  }
  versions <- sort(
    x = list.files(
      path = file.path(out, "versions"),
      pattern = "\\.docx$",
      full.names = TRUE
    ),
    decreasing = TRUE
  )
  if (length(x = versions) > 0L) {
    back <- .WordRead(docx = docx, changes = "reject")$text
    sent <- lapply(
      X = versions,
      FUN = function(version) {
        .WordRead(docx = version, changes = "accept")$text
      }
    )
    # the copy that was sent: the fewest paragraphs that differ
    distance <- vapply(
      X = sent,
      FUN = function(text) {
        length(x = setdiff(x = text, y = back)) +
          length(x = setdiff(x = back, y = text))
      },
      FUN.VALUE = integer(length = 1L)
    )
    best <- which.min(x = distance)
    compared <- paste0("Compared with `", basename(path = versions[best]), "`.")
    untracked <- .WordUntracked(sent = sent[[best]], back = back)
  } else {
    compared <- "No copy in `versions/`: edits without Track Changes not read."
    untracked <- character(length = 0L)
  }
  marked <- .WordRead(docx = docx, changes = "all")
  # comments that came from the notes for the co-authors (LatexWord()):
  # in the copy that was sent, or notes in the clean copy
  key <- function(author,
                  text) {
    paste(
      tolower(x = author),
      gsub(pattern = "[^[:alnum:]]", replacement = "", x = tolower(x = text))
    )
  }
  notes <- character(length = 0L)
  tex <- file.path(path, ".setup", "latex", "clean", stem, paste0(stem, ".tex"))
  if (file.exists(tex)) {
    found <- .LatexWordNotes(
      text = paste(readLines(con = tex, warn = FALSE), collapse = "\n")
    )
    notes <- key(author = found$author, text = found$text)
  }
  if (length(x = versions) > 0L) {
    sent_edits <- do.call(
      what = rbind,
      args = .WordRead(docx = versions[best], changes = "all")$edits
    )
    if (!is.null(x = sent_edits)) {
      sent_edits <- sent_edits[sent_edits$type == "comment", , drop = FALSE]
      notes <- c(notes, key(author = sent_edits$author, text = sent_edits$text))
    }
  }
  marked$edits <- lapply(
    X = marked$edits,
    FUN = function(edits) {
      if (!is.null(x = edits)) {
        note <- edits$type == "comment" &
          key(author = edits$author, text = edits$text) %in% notes
        edits <- edits[!note, , drop = FALSE]
        if (nrow(x = edits) == 0L) {
          edits <- NULL
        }
      }
      edits
    }
  )
  edited <- which(
    x = !vapply(
      X = marked$edits,
      FUN = is.null,
      FUN.VALUE = logical(length = 1L)
    )
  )
  total <- 0L
  tracked <- character(length = 0L)
  for (i in edited) {
    edits <- marked$edits[[i]]
    total <- total + nrow(x = edits)
    tracked <- c(
      tracked,
      paste0(
        "### Paragraph ",
        i,
        if (nzchar(x = marked$heading[i])) {
          paste0(" (", marked$heading[i], ")")
        }
      ),
      "",
      paste0(
        "- ",
        edits$type,
        ", ",
        edits$author,
        ifelse(
          test = is.na(x = edits$date),
          yes = "",
          no = paste0(", ", edits$date)
        ),
        ": ",
        edits$text,
        ifelse(
          test = edits$type == "comment",
          yes = "",
          no = flag(x = edits$text, table = marked$table[i])
        )
      ),
      "",
      paste(">", marked$text[i]),
      ""
    )
  }
  name <- sub(
    pattern = "\\.docx$",
    replacement = "",
    x = basename(path = docx),
    ignore.case = TRUE
  )
  target <- file.path(out, paste0("incoming-", name, ".md"))
  writeLines(
    text = enc2utf8(
      x = c(
        paste0("# Edits in ", basename(path = docx)),
        "",
        paste0(
          "Port them into the source of ",
          stem,
          ". Marks: `{++new++}`, `{--old--}`, `{>>comment<<}`."
        ),
        "",
        "## Tracked changes and comments",
        "",
        if (length(x = tracked) > 0L) {
          tracked
        } else {
          c("None.", "")
        },
        "## Edits without Track Changes",
        "",
        paste(compared, "Marks: `[-old-]`, `{+new+}`."),
        "",
        if (length(x = untracked) > 0L) {
          # flagged by the changed words only
          words <- regmatches(
            x = untracked,
            m = gregexpr(
              pattern = "\\[-.*?-\\]|\\{\\+.*?\\+\\}",
              text = untracked,
              perl = TRUE
            )
          )
          words <- vapply(
            X = words,
            FUN = paste,
            FUN.VALUE = character(length = 1L),
            collapse = " "
          )
          paste0("- ", untracked, flag(x = words, table = FALSE))
        } else {
          "None."
        }
      )
    ),
    con = target,
    useBytes = TRUE
  )
  message(
    paste0(
      "\n\n",
      total,
      " tracked change(s) and comment(s), ",
      length(x = untracked),
      " paragraph(s) edited without Track Changes.\nList: ",
      target,
      "\n\n"
    )
  )
  invisible(x = target)
}
