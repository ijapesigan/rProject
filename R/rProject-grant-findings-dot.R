#' Compare One Attachment With Its Limits
#'
#' Page limits, paper size, fonts that are not embedded, encryption, the
#' lines of a project summary, and text that is still to be written are
#' errors. What is estimated from positions in the PDF (margins, font size,
#' density, line spacing) and the count of sentences are warnings.
#'
#' @author Ivan Jacob Agaloos Pesigan
#'
#' @param limit Data frame.
#'   One row of `.setup/grant/limits.tsv`.
#' @param pdf Character string.
#'   Path of the attachment's PDF.
#' @param sources Character vector.
#'   Paths where the attachment's source may be, to tell a stale PDF.
#' @param resubmission Logical.
#'   The application is a resubmission.
#' @return Returns a data frame with the columns `attachment`, `status`
#'   (`"error"`, `"warning"`, `"ok"`, or `"none"`), and `detail`.
#' @examples
#' \dontrun{
#' .GrantFindings(
#'   limit = limits[1, ],
#'   pdf = ".setup/latex/pdf/specific-aims.pdf",
#'   sources = ".setup/latex/specific-aims.Rtex",
#'   resubmission = FALSE
#' )
#' }
#' @keywords internal
#' @noRd
.GrantFindings <- function(limit,
                           pdf,
                           sources,
                           resubmission) {
  errors <- character(length = 0L)
  warnings <- character(length = 0L)
  ok <- character(length = 0L)
  exists <- file.exists(pdf)
  only_resubmission <- limit$required == "resubmission"
  if (!exists) {
    if (limit$required == "yes" || (only_resubmission && resubmission)) {
      errors <- "missing"
    }
  } else {
    if (only_resubmission && !resubmission) {
      errors <- "not allowed in a new application"
    }
    sources <- sources[file.exists(sources)]
    if (any(file.mtime(sources) > file.mtime(pdf))) {
      warnings <- "older than its source: run make latex"
    }
    x <- .GrantPdf(file = pdf)
    if (x$encrypted) {
      errors <- c(errors, "encrypted, or not a readable PDF")
    } else {
      over <- function(value, unit) {
        max <- limit[[unit]]
        if (is.na(x = max)) {
          paste(value, unit)
        } else {
          paste(value, "of", max, unit)
        }
      }
      ok <- over(value = x$pages, unit = "pages")
      if (isTRUE(x = x$pages > limit$pages)) {
        errors <- c(errors, over(value = x$pages, unit = "pages"))
      }
      if (isTRUE(x = x$lines > limit$lines)) {
        errors <- c(errors, over(value = x$lines, unit = "lines"))
      }
      if (isTRUE(x = x$sentences > limit$sentences)) {
        warnings <- c(warnings, over(value = x$sentences, unit = "sentences"))
      }
      if (!x$letter) {
        errors <- c(errors, "larger than letter paper")
      }
      if (!x$embedded) {
        errors <- c(errors, "a font is not embedded")
      }
      if (grepl(pattern = "[To be written]", x = x$text, fixed = TRUE)) {
        errors <- c(errors, "still to be written")
      }
      if (length(x = x$margin) > 0L) {
        warnings <- c(
          warnings,
          paste(
            "text within 0.5 inch of the edge on page",
            paste(x$margin, collapse = ", ")
          )
        )
      }
      # subscripts and superscripts are small in every document
      if (x$small > 0.03) {
        warnings <- c(
          warnings,
          paste0(
            round(x = 100 * x$small),
            "% of the characters are below 11 points"
          )
        )
      }
      if (isTRUE(x = x$density > 15)) {
        warnings <- c(
          warnings,
          paste(round(x = x$density, digits = 1), "characters per inch (15)")
        )
      }
      if (isTRUE(x = x$spacing > 6.05)) {
        warnings <- c(
          warnings,
          paste(round(x = x$spacing, digits = 1), "lines per inch (6)")
        )
      }
    }
  }
  if (length(x = errors) == 0L && length(x = warnings) == 0L) {
    status <- ifelse(test = exists, yes = "ok", no = "none")
    detail <- ifelse(
      test = exists,
      yes = paste(ok, collapse = ""),
      no = sub(
        pattern = ": $",
        replacement = "",
        x = paste0("not included: ", limit$note)
      )
    )
  } else {
    status <- rep(
      x = c("error", "warning"),
      times = c(length(x = errors), length(x = warnings))
    )
    detail <- c(errors, warnings)
  }
  data.frame(
    attachment = limit$file,
    status = status,
    detail = detail
  )
}
