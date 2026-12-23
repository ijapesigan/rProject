#' Measure a PDF Against the Format Rules of a Grant
#'
#' Positions and font sizes come from `pdftools::pdf_data()`. They are those
#' of the text only (not of figures), and positions are rounded to a point,
#' so what is derived from them is an estimate.
#'
#' @author Ivan Jacob Agaloos Pesigan
#'
#' @param file Character string.
#'   Path of the PDF.
#' @param margin Numeric.
#'   Smallest margin, in points.
#' @param size Numeric.
#'   Smallest font size, in points.
#' @return Returns a list: `encrypted`, `pages`, `letter` (every page is
#'   letter size or smaller), `embedded` (every font is), `text`, `lines`
#'   (lines of text), `sentences`, `margin` (pages with text in the
#'   margins), `small` (share of the characters below `size`), `density`
#'   (characters per inch), and `spacing` (lines per inch). An encrypted
#'   file has the first element only.
#' @examples
#' \dontrun{
#' .GrantPdf(file = "specific-aims.pdf")
#' }
#' @keywords internal
#' @noRd
.GrantPdf <- function(file,
                      margin = 36,
                      size = 11) {
  info <- tryCatch(
    expr = pdftools::pdf_info(pdf = file),
    error = function(e) {
      list(encrypted = TRUE)
    }
  )
  if (info$encrypted) {
    out <- list(encrypted = TRUE)
  } else {
    pages <- pdftools::pdf_pagesize(pdf = file)
    fonts <- pdftools::pdf_fonts(pdf = file)
    data <- pdftools::pdf_data(pdf = file, font_info = TRUE)
    words <- do.call(
      what = rbind,
      args = lapply(
        X = seq_along(along.with = data),
        FUN = function(i) {
          x <- as.data.frame(x = data[[i]])
          data.frame(
            page = rep(x = i, times = nrow(x = x)),
            left = x$x,
            right = x$x + x$width,
            # the height depends on the font file; the middle does not
            middle = x$y + x$height / 2,
            chars = nchar(x = x$text),
            size = x$font_size,
            text = x$text
          )
        }
      )
    )
    out <- c(
      list(
        encrypted = FALSE,
        pages = info$pages,
        # a landscape page is accepted too
        letter = all(
          pmin(pages$width, pages$height) <= 612.5 &
            pmax(pages$width, pages$height) <= 792.5
        ),
        embedded = all(fonts$embedded)
      ),
      .GrantPdfText(
        words = words,
        pages = pages,
        margin = margin,
        size = size
      )
    )
  }
  out
}
