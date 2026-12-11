## ---- test-rProject-log-item-dot
lapply(
  X = 1,
  FUN = function(i,
                 text) {
    testthat::test_that(
      desc = text,
      code = {
        testthat::expect_equal(
          object = .LogItem(x = c("R/a.R", "notes/a b.pdf")),
          expected = c("- R/a.R", "- `notes/a b.pdf`")
        )
      }
    )
    testthat::test_that(
      desc = paste(text, "the names are read back whole"),
      code = {
        file <- tempfile(fileext = ".md")
        writeLines(
          text = c(
            "## Files to update in Overleaf",
            .LogItem(x = c("R/a.R", "notes/a b.pdf")),
            "- New: `notes/c d.txt` (a note)",
            "- `make lint` passes",
            "### Delete in Overleaf",
            "- `notes/Old (1) file.pdf`"
          ),
          con = file
        )
        files <- .VerifyLogFiles(log_file = file, project = "rProject")
        testthat::expect_equal(
          object = files$file,
          expected = c(
            "R/a.R",
            "notes/a b.pdf",
            "notes/c d.txt",
            "notes/Old (1) file.pdf"
          )
        )
        testthat::expect_equal(
          object = files$action,
          expected = c("upload", "upload", "upload", "delete")
        )
        unlink(x = file)
      }
    )
  },
  text = "test-rProject-log-item-dot"
)
