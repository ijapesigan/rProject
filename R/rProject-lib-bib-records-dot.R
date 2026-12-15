.LibBibRecords <- function(file) {
  # the records of a BibTeX file from the web (any layout): one row per entry
  # with doi, title, and year, read with patterns; only a hint for the scan
  lines <- readLines(con = file, warn = FALSE)
  lines <- iconv(x = lines, from = "UTF-8", to = "UTF-8", sub = "")
  starts <- grep(
    pattern = paste0(
      "^[[:space:]]*@(?!comment|string|preamble)",
      "[A-Za-z]+[[:space:]]*\\{"
    ),
    x = lines,
    perl = TRUE,
    ignore.case = TRUE
  )
  records <- lapply(
    X = seq_along(along.with = starts),
    FUN = function(i) {
      end <- c(starts[-1] - 1L, length(x = lines))[i]
      block <- paste(lines[starts[i]:end], collapse = " ")
      field <- function(name) {
        hit <- regmatches(
          x = block,
          m = regexpr(
            pattern = paste0(
              "(?i)[,[:space:]]",
              name,
              "[[:space:]]*=[[:space:]]*",
              "[{\"]*\\K[^}\"]*?(?=[}\"]|,[[:space:]]*[A-Za-z]+[[:space:]]*=|$)"
            ),
            text = block,
            perl = TRUE
          )
        )
        trimws(x = c(hit, NA_character_)[1])
      }
      doi <- sub(
        pattern = "^https?://(dx\\.)?doi\\.org/",
        replacement = "",
        x = field(name = "doi"),
        ignore.case = TRUE
      )
      data.frame(
        doi = doi,
        title = field(name = "title"),
        year = substr(
          x = c(field(name = "year"), field(name = "date"))[
            ifelse(test = is.na(x = field(name = "year")), yes = 2L, no = 1L)
          ],
          start = 1,
          stop = 4
        ),
        stringsAsFactors = FALSE
      )
    }
  )
  do.call(
    what = rbind,
    args = c(
      list(
        data.frame(
          doi = character(length = 0),
          title = character(length = 0),
          year = character(length = 0),
          stringsAsFactors = FALSE
        )
      ),
      records
    )
  )
}
