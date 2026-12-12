## ---- test-rProject-word-pull
lapply(
  X = 1,
  FUN = function(i,
                 text) {
    testthat::skip_on_cran()
    tools <- Sys.which(names = c("pandoc", "git"))
    testthat::skip_if(condition = any(!nzchar(x = tools)))
    root <- tempfile(pattern = "pull")
    out <- file.path(root, ".setup", "latex", "clean", "ms-word")
    dir.create(path = file.path(out, "versions"), recursive = TRUE)
    word <- function(lines,
                     docx) {
      md <- tempfile(fileext = ".md")
      writeLines(text = lines, con = md)
      .WordPandoc(args = c(md, "--from=markdown", paste0("--output=", docx)))
      unlink(x = md)
    }
    word(
      lines = c("# Intro", "", "One old text.", "", "Two words here."),
      docx = file.path(out, "versions", "ms-2026-12-10-100000.docx")
    )
    word(
      lines = c("# Other", "", "Not this version.", "", "At all."),
      docx = file.path(out, "versions", "ms-2026-12-11-100000.docx")
    )
    back <- file.path(root, "back.docx")
    by <- function(type) {
      paste0(
        "{.",
        type,
        " id=\"1\" author=\"Ann\" date=\"2026-12-12T00:00:00Z\"}"
      )
    }
    word(
      lines = c(
        "# Intro",
        "",
        paste0(
          "One [old]",
          by(type = "deletion"),
          "[new 5]",
          by(type = "insertion"),
          " text."
        ),
        "",
        paste0(
          "[Why?]",
          by(type = "comment-start"),
          "Two[]{.comment-end id=\"1\"} terms here."
        ),
        "",
        paste0(
          "[Paid how much?]",
          sub(
            pattern = "id=\"1\"",
            replacement = "id=\"2\"",
            x = by(type = "comment-start")
          ),
          "At[]{.comment-end id=\"2\"} all."
        )
      ),
      docx = back
    )
    # a note for the co-authors in the clean copy: its comment is not listed
    dir.create(path = file.path(root, ".setup", "latex", "clean", "ms"))
    writeLines(
      text = c("% NOTE (Ann): Paid how", "% NOTE (Ann): much?", "Text."),
      con = file.path(root, ".setup", "latex", "clean", "ms", "ms.tex")
    )
    target <- suppressMessages(
      expr = WordPull(path = root, file = "ms", docx = back)
    )
    lines <- readLines(con = target)
    has <- function(pattern) {
      any(grepl(pattern = pattern, x = lines, fixed = TRUE))
    }
    testthat::test_that(
      desc = paste(text, "lists the tracked changes and the comment"),
      code = {
        testthat::expect_true(
          object = has(pattern = "- deletion, Ann, 2026-12-12: old")
        )
        testthat::expect_true(
          object = has(
            pattern = paste(
              "- insertion, Ann, 2026-12-12: new 5",
              "**(number or table"
            )
          )
        )
        testthat::expect_true(
          object = has(pattern = "- comment, Ann, 2026-12-12: Why?")
        )
        testthat::expect_true(
          object = has(pattern = "> One {--old--}{++new 5++} text.")
        )
        testthat::expect_true(object = has(pattern = "(Intro)"))
      }
    )
    testthat::test_that(
      desc = paste(text, "leaves out the comments from the notes"),
      code = {
        testthat::expect_false(object = has(pattern = "Paid how much?"))
      }
    )
    testthat::test_that(
      desc = paste(text, "finds the edit without Track Changes"),
      code = {
        testthat::expect_true(object = has(pattern = "ms-2026-12-10-100000"))
        testthat::expect_true(
          object = has(pattern = "Two [-words-]{+terms+} here.")
        )
      }
    )
    testthat::test_that(
      desc = paste(text, "stops without a Word file"),
      code = {
        testthat::expect_error(
          object = WordPull(path = root, file = "ms", docx = "none.docx"),
          regexp = "No Word file"
        )
      }
    )
    unlink(x = root, recursive = TRUE)
  },
  text = "test-rProject-word-pull"
)
