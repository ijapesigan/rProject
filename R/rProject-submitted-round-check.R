.CheckSubmittedRound <- function(round) {
  # the name of a round is part of a folder name: letters, digits, dots,
  # hyphens, and underscores
  ok <- is.character(x = round) && length(x = round) == 1L &&
    grepl(pattern = "^[A-Za-z0-9][A-Za-z0-9._-]*$", x = round)
  if (!ok) {
    stop(
      paste0(
        "\n\nSubmitted: ROUND is the name of the round (letters, digits,",
        " \".\", \"-\", \"_\"), for example ROUND=r1.\n\n"
      ),
      call. = FALSE
    )
  }
  invisible(x = round)
}
