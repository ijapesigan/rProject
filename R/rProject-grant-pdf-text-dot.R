#' Measure the Text of a Grant's PDF
#'
#' @author Ivan Jacob Agaloos Pesigan
#'
#' @param words Data frame.
#'   One row per word: `page`, `left`, `right`, `middle` (from the top of
#'   the page), `chars`, `size`, and `text`.
#' @param pages Data frame.
#'   The `width` and `height` of each page.
#' @param margin Numeric.
#'   Smallest margin, in points.
#' @param size Numeric.
#'   Smallest font size, in points.
#' @return Returns the elements `text` to `spacing` of `.GrantPdf()`;
#'   `density` and `spacing` are `NA` with too little text to tell.
#' @examples
#' \dontrun{
#' .GrantPdfText(words = words, pages = pages, margin = 36, size = 11)
#' }
#' @keywords internal
#' @noRd
.GrantPdfText <- function(words,
                          pages,
                          margin,
                          size) {
  density <- NA_real_
  spacing <- NA_real_
  lines <- 0L
  outside <- integer(length = 0L)
  small <- 0
  text <- paste(words$text, collapse = " ")
  if (nrow(x = words) > 0L) {
    # one point of tolerance: positions are rounded
    outside <- unique(
      x = words$page[
        words$left < margin - 1 |
          words$middle - 0.35 * words$size < margin - 1 |
          words$right > pages$width[words$page] - margin + 1 |
          words$middle + 0.35 * words$size >
            pages$height[words$page] - margin + 1
      ]
    )
    small <- sum(words$chars[words$size < size - 0.01]) / sum(words$chars)
    # the lines are those of the main size: a subscript starts none
    sizes <- tapply(
      X = words$chars,
      INDEX = round(x = words$size, digits = 1),
      FUN = sum
    )
    main <- as.numeric(x = names(x = sizes)[which.max(x = sizes)])
    body <- words[words$size >= main - 0.1, ]
    body <- body[order(body$page, body$middle, body$left), ]
    line <- cumsum(
      x = c(
        TRUE,
        diff(x = body$page) != 0 | diff(x = body$middle) > 4
      )
    )
    lines <- max(line)
    rows <- do.call(
      what = rbind,
      args = lapply(
        X = split(x = body, f = line),
        FUN = function(x) {
          data.frame(
            page = x$page[1],
            middle = stats::median(x = x$middle),
            chars = sum(x$chars) + nrow(x = x) - 1,
            inches = (max(x$right) - min(x$left)) / 72
          )
        }
      )
    )
    long <- rows[rows$inches > 5, ]
    if (nrow(x = long) > 0L) {
      density <- stats::median(x = long$chars / long$inches)
    }
    gaps <- diff(x = rows$middle)[diff(x = rows$page) == 0]
    if (length(x = gaps) > 0L) {
      spacing <- 72 / stats::median(x = gaps)
    }
  }
  list(
    text = text,
    lines = lines,
    sentences = lengths(
      x = regmatches(
        x = text,
        m = gregexpr(pattern = "[.!?]+[)\"']*(\\s|$)", text = text)
      )
    ),
    margin = outside,
    small = small,
    density = density,
    spacing = spacing
  )
}
