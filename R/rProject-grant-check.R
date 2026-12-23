#' Check the Attachments of a Grant Application
#'
#' Compares each PDF in `.setup/latex/pdf/` with `.setup/grant/limits.tsv`
#' (one row per attachment: when it is required, and its limits), and
#' reports the days left and the budget from `.setup/grant/grant.dcf`.
#'
#' - **Errors**: a required attachment that is missing, too many pages, a
#'   project summary with too many lines, paper larger than letter, a font
#'   that is not embedded, an encrypted file, a file name the sponsor does
#'   not take, text still to be written, and a budget above the cap.
#' - **Warnings**: text in the margins, characters below 11 points, more
#'   than 15 characters or six lines per inch, and the count of sentences.
#'   They are estimated from positions in the PDF: look at the page. Also
#'   a PDF older than its source, and a date that is missing or past.
#'
#' Of the files in `.setup/grant/forms/` (certified forms, signed letters),
#' only the name is checked. The limits are the sponsor's general ones: the
#' text of the funding opportunity comes first, so change `limits.tsv` when
#' it differs.
#'
#' @author Ivan Jacob Agaloos Pesigan
#'
#' @inheritParams LibPaths
#' @param error Logical.
#'   If `TRUE`, stop with an error when a check fails.
#' @param today Date.
#'   The day the days left are counted from.
#' @return Returns a data frame with the columns `attachment`, `status`,
#'   and `detail`, invisibly.
#' @examples
#' \dontrun{
#' GrantCheck(path = getwd())
#' }
#' @export
GrantCheck <- function(path,
                       error = FALSE,
                       today = Sys.Date()) {
  folder <- file.path(path, ".setup", "grant")
  files <- file.path(folder, c("grant.dcf", "limits.tsv"))
  if (!all(file.exists(files))) {
    stop(
      paste0(
        "\n\nNot found: ",
        paste(files[!file.exists(files)], collapse = ", "),
        ".\nIs the type \"grant\", with a sponsor, in",
        " .setup/scripts/project.R?\n\n"
      ),
      call. = FALSE
    )
  }
  if (!requireNamespace(package = "pdftools", quietly = TRUE)) {
    stop(
      "\n\nGrantCheck() needs the package pdftools.\n\n",
      call. = FALSE
    )
  }
  grant <- read.dcf(file = files[1])[1, ]
  limits <- utils::read.delim(
    file = files[2],
    colClasses = "character",
    na.strings = "",
    quote = ""
  )
  for (column in c("pages", "lines", "sentences")) {
    limits[[column]] <- as.numeric(x = limits[[column]])
  }
  limits$note[is.na(x = limits$note)] <- ""
  latex <- file.path(path, ".setup", "latex")
  resubmission <- identical(
    x = tolower(x = trimws(x = unname(obj = grant["Application"]))),
    y = "resubmission"
  )
  rows <- lapply(
    X = seq_len(length.out = nrow(x = limits)),
    FUN = function(i) {
      stem <- limits$file[i]
      .GrantFindings(
        limit = limits[i, ],
        pdf = file.path(latex, "pdf", paste0(stem, ".pdf")),
        sources = file.path(latex, paste0(stem, c(".Rtex", ".tex"))),
        resubmission = resubmission
      )
    }
  )
  compiled <- list.files(
    path = file.path(latex, "pdf"),
    pattern = "\\.pdf$"
  )
  forms <- list.files(path = file.path(folder, "forms"), pattern = "\\.pdf$")
  extra <- setdiff(x = compiled, y = paste0(limits$file, ".pdf"))
  # NIH: at most 50 characters with the extension, from a short list
  names <- c(compiled, forms)
  bad <- names[
    nchar(x = names) > 50 |
      grepl(pattern = "[^][A-Za-z0-9_ .(){}~!,'@#$%+=-]", x = names) |
      grepl(pattern = "^ |  | \\.pdf$", x = names) |
      duplicated(x = tolower(x = names))
  ]
  out <- do.call(
    what = rbind,
    args = c(
      rows,
      list(
        data.frame(
          attachment = extra,
          status = rep(x = "warning", times = length(x = extra)),
          detail = rep(x = "not in limits.tsv", times = length(x = extra))
        ),
        data.frame(
          attachment = bad,
          status = rep(x = "error", times = length(x = bad)),
          detail = rep(x = "file name not accepted", times = length(x = bad))
        ),
        .GrantApplication(grant = grant, today = today)
      )
    )
  )
  rownames(x = out) <- NULL
  message(
    paste0(
      "\n\n",
      paste(
        format(x = out$attachment),
        format(x = toupper(x = out$status)),
        out$detail,
        collapse = "\n"
      ),
      "\n\nThe funding opportunity's own limits come first",
      " (.setup/grant/limits.tsv).\n\n"
    )
  )
  failed <- sum(out$status == "error")
  if (error && failed > 0L) {
    stop(
      paste0("\n\nGrantCheck(): ", failed, " errors.\n\n"),
      call. = FALSE
    )
  }
  invisible(x = out)
}
