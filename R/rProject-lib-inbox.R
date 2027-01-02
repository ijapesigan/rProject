#' Scan an Inbox of Full Texts for the lib-* Library
#'
#' Reads the files of an inbox folder and writes a table of what to do with
#' each: nothing is filed, moved, or removed.
#'
#' - PDF, EPUB, and DjVu: the DOI, arXiv id, or ISBN in the first pages
#'   (`pdftotext`, `djvutxt`, or the EPUB's metadata);
#' - `.bib` and `.ris`: each record and its DOI;
#' - matched against every filed full text by its bytes, then against every
#'   `lib-*` entry by DOI and title.
#'
#' A file is called a duplicate only when its bytes are filed, or when both
#' the DOI and the title of an entry are in it; a lone DOI or title may be
#' that of a cited work, so it is asked about.
#'
#' The actions are `new` (an entry to add), `full text` (the entry exists
#' without one), `duplicate`, `skip` (an EPUB or a record next to its PDF),
#' and `ask` (what only the user can decide, such as a preprint, a file with
#' no identifier, or a key already in use).
#' The files come from the web: they are read as data, never run.
#' Only DOIs and arXiv ids are sent out (to Crossref, DataCite, and PubMed).
#'
#' @author Ivan Jacob Agaloos Pesigan
#'
#' @inheritParams LibAdd
#' @param path Character string. The inbox folder.
#' @param out Character string or `NULL`.
#'   The tab-separated file to write.
#'   If `NULL`, `tmp/YYYY-MM-DD-lib-inbox.tsv` under `root`.
#' @return Returns a data frame with the columns
#'   `file`, `identifier`, `action`, `repository`, `key`, and `questions`,
#'   invisibly.
#' @examples
#' \dontrun{
#' LibInbox(path = "inbox", root = "...")
#' }
#' @export
LibInbox <- function(path,
                     root,
                     out = NULL) {
  if (!dir.exists(paths = path)) {
    stop(paste0("\n\n", path, " is not a folder.\n\n"), call. = FALSE)
  }
  files <- list.files(path = path, full.names = TRUE)
  files <- files[
    !dir.exists(paths = files) &
      !grepl(pattern = "^README", x = basename(path = files))
  ]
  repos <- list.files(
    path = root,
    pattern = "^lib-[0-9]{4}-[0-9]{4}-[a-z]+$",
    full.names = TRUE
  )
  # without the library, every file would be called new
  if (length(x = repos) == 0L) {
    stop(
      paste0("\n\nNo lib-* folder in ", root, ".\n\n"),
      call. = FALSE
    )
  }
  library <- .LibRead(paths = repos)
  if (nrow(x = library) > 0L) {
    library <- library[library$ok, , drop = FALSE]
  }
  notes <- .LibNotesAll(library = library, root = root)
  rows <- lapply(
    X = files,
    FUN = function(file) {
      # one unreadable file does not stop the scan
      tryCatch(
        expr = .LibInboxFileRows(
          file = file,
          library = library,
          notes = notes,
          root = root
        ),
        error = function(e) {
          .LibInboxRow(
            file = basename(path = file),
            action = "ask: could not be read",
            questions = conditionMessage(c = e)
          )
        }
      )
    }
  )
  empty <- .LibInboxRow(file = "", action = "")[0, ]
  plan <- do.call(what = rbind, args = c(list(empty), rows))
  # a work that is in the inbox twice is filed once
  full <- plan$action %in% c("new", "full text")
  repeated <- full & duplicated(
    x = paste(plan$repository, plan$key, full)
  )
  plan$action[repeated] <- "ask: the same work is in the inbox twice"
  if (is.null(x = out)) {
    out <- file.path(root, "tmp", paste0(Sys.Date(), "-lib-inbox.tsv"))
  }
  dir.create(path = dirname(path = out), showWarnings = FALSE, recursive = TRUE)
  utils::write.table(
    x = plan,
    file = out,
    sep = "\t",
    quote = FALSE,
    row.names = FALSE,
    fileEncoding = "UTF-8"
  )
  counts <- table(sub(pattern = ":.*$", replacement = "", x = plan$action))
  message(
    paste0(
      "\n\nLibInbox: ",
      length(x = files),
      " files; ",
      paste(counts, names(x = counts), collapse = ", "),
      ". Table: ",
      out,
      "\n\n"
    )
  )
  invisible(x = plan)
}
