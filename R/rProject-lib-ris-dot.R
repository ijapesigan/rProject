.LibRis <- function(file) {
  # the records of a RIS file: one row per record with doi, title, and year
  lines <- readLines(con = file, warn = FALSE)
  lines <- iconv(x = lines, from = "UTF-8", to = "UTF-8", sub = "")
  starts <- grep(pattern = "^\\W*TY[[:space:]]+-", x = lines)
  records <- lapply(
    X = seq_along(along.with = starts),
    FUN = function(i) {
      end <- c(starts[-1] - 1L, length(x = lines))[i]
      block <- lines[starts[i]:end]
      tag <- function(pattern) {
        hit <- grep(
          pattern = paste0("^(", pattern, ")[[:space:]]+-"),
          x = block,
          value = TRUE
        )
        sub(
          pattern = "^[A-Z0-9]{2}[[:space:]]+-[[:space:]]*",
          replacement = "",
          x = hit[1]
        )
      }
      doi <- sub(
        pattern = "^(https?://(dx\\.)?doi\\.org/|doi:[[:space:]]*)",
        replacement = "",
        x = tag(pattern = "DO"),
        ignore.case = TRUE
      )
      data.frame(
        doi = doi,
        title = tag(pattern = "TI|T1"),
        year = substr(x = tag(pattern = "PY|Y1"), start = 1, stop = 4),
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
