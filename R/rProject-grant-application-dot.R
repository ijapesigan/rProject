#' Check the Dates and the Budget of a Grant Application
#'
#' @author Ivan Jacob Agaloos Pesigan
#'
#' @param grant Named character vector.
#'   The fields of `.setup/grant/grant.dcf`.
#' @param today Date.
#'   The day the days left are counted from.
#' @return Returns a data frame with the columns `attachment` (the field),
#'   `status`, and `detail`.
#' @examples
#' \dontrun{
#' .GrantApplication(
#'   grant = c("Due" = "2027-02-16", "Direct-Costs-Year-1" = "150000"),
#'   today = Sys.Date()
#' )
#' }
#' @keywords internal
#' @noRd
.GrantApplication <- function(grant,
                              today) {
  row <- function(attachment, status, detail) {
    data.frame(attachment = attachment, status = status, detail = detail)
  }
  field <- function(name) {
    value <- unname(obj = grant[name])
    ifelse(test = is.na(x = value), yes = "", no = trimws(x = value))
  }
  rows <- lapply(
    X = c("Due-Internal", "Due"),
    FUN = function(name) {
      due <- as.Date(x = field(name = name), format = "%Y-%m-%d")
      if (is.na(x = due)) {
        row(attachment = name, status = "warning", detail = "no date yet")
      } else {
        left <- as.integer(x = due - today)
        row(
          attachment = name,
          status = ifelse(test = left < 0L, yes = "warning", no = "ok"),
          detail = paste0(due, " (", left, " days left)")
        )
      }
    }
  )
  dollars <- function(name) {
    suppressWarnings(
      expr = as.numeric(
        x = gsub(pattern = "[$, ]", replacement = "", x = field(name = name))
      )
    )
  }
  years <- grep(
    pattern = "^Direct-Costs-Year-",
    x = names(x = grant),
    value = TRUE
  )
  costs <- vapply(
    X = years,
    FUN = dollars,
    FUN.VALUE = numeric(length = 1)
  )
  money <- function(x) {
    paste0("$", format(x = x, big.mark = ",", scientific = FALSE, trim = TRUE))
  }
  if (all(is.na(x = costs))) {
    budget <- row(
      attachment = "Direct-Costs",
      status = "warning",
      detail = "no budget yet"
    )
  } else {
    total <- sum(costs, na.rm = TRUE)
    problems <- character(length = 0L)
    if (isTRUE(x = max(costs, na.rm = TRUE) > dollars(name = "Cap-Year"))) {
      problems <- paste(
        money(x = max(costs, na.rm = TRUE)),
        "in one year; the cap is",
        money(x = dollars(name = "Cap-Year"))
      )
    }
    if (isTRUE(x = total > dollars(name = "Cap-Total"))) {
      problems <- c(
        problems,
        paste(
          money(x = total),
          "in total; the cap is",
          money(x = dollars(name = "Cap-Total"))
        )
      )
    }
    detail <- money(x = total)
    if (length(x = problems) > 0L) {
      detail <- paste(problems, collapse = "; ")
    }
    budget <- row(
      attachment = "Direct-Costs",
      status = ifelse(
        test = length(x = problems) > 0L,
        yes = "error",
        no = "ok"
      ),
      detail = detail
    )
  }
  do.call(what = rbind, args = c(rows, list(budget)))
}
