## ---- test-rProject-lib-inbox
lapply(
  X = 1,
  FUN = function(i,
                 text) {
    testthat::skip_on_cran()
    library_root <- function() {
      root <- tempfile(pattern = "inbox root ")
      bib <- file.path(root, "lib-2020-2029-article", ".setup", "latex", "bib")
      dir.create(path = bib, recursive = TRUE)
      writeLines(
        text = c(
          "@Article{Doe-2021,",
          "  author = {Jane Doe},",
          "  date = {2021},",
          "  journaltitle = {Journal},",
          paste(
            "  title = {A long enough title about continuous-time",
            "models},"
          ),
          "  doi = {10.1000/known},",
          "}"
        ),
        con = file.path(bib, "lib-2020-2029-article-Doe-2021.bib")
      )
      dir.create(path = file.path(root, "inbox"))
      root
    }
    testthat::test_that(
      desc = paste(text, "lists records, skips, and unknown files"),
      code = {
        root <- library_root()
        inbox <- file.path(root, "inbox")
        writeLines(
          text = c("@article{x,", "  doi = {10.1000/KNOWN},", "}"),
          con = file.path(inbox, "known.bib")
        )
        writeLines(
          text = c("TY  - JOUR", "TI  - No identifier", "ER  - "),
          con = file.path(inbox, "no-doi.ris")
        )
        writeLines(text = "x", con = file.path(inbox, "notes.txt"))
        writeLines(text = "x", con = file.path(inbox, "README.md"))
        out <- file.path(root, "plan.tsv")
        table <- suppressMessages(
          expr = LibInbox(path = inbox, root = root, out = out)
        )
        testthat::expect_identical(
          object = table$file,
          expected = c("known.bib", "no-doi.ris", "notes.txt")
        )
        testthat::expect_identical(
          object = sub(pattern = ":.*$", replacement = "", x = table$action),
          expected = c("duplicate", "ask", "ask")
        )
        testthat::expect_true(object = file.exists(out))
      }
    )
    testthat::test_that(
      desc = paste(text, "matches a full text by DOI and drafts a new one"),
      code = {
        root <- library_root()
        inbox <- file.path(root, "inbox")
        file.create(file.path(inbox, c("a.pdf", "a.epub", "b.pdf")))
        testthat::local_mocked_bindings(
          .LibText = function(file) {
            if (basename(path = file) == "a.pdf") {
              paste(
                "A long enough title about continuous-time models",
                "doi: 10.1000/known."
              )
            } else {
              "A new work\nhttps://doi.org/10.1000/new"
            }
          },
          .LibCrossref = function(doi) {
            list(
              type = "journal-article",
              DOI = doi,
              title = list("A new work"),
              author = list(list(given = "Ann", family = "ROE")),
              issued = list(`date-parts` = list(list(2022))),
              abstract = "Abstract.",
              `container-title` = list("Journal")
            )
          }
        )
        table <- suppressMessages(
          expr = LibInbox(
            path = inbox,
            root = root,
            out = file.path(root, "plan.tsv")
          )
        )
        testthat::expect_identical(
          object = table$action,
          expected = c("skip: the PDF is used", "full text", "new")
        )
        testthat::expect_identical(
          object = table$key,
          expected = c("", "Doe-2021", "Roe-2022")
        )
      }
    )
    testthat::test_that(
      desc = paste(text, "calls a duplicate only what it can show"),
      code = {
        root <- library_root()
        inbox <- file.path(root, "inbox")
        notes <- file.path(
          root,
          "lib-2020-2029-article",
          ".setup",
          "notes",
          "pdf"
        )
        dir.create(path = notes, recursive = TRUE)
        writeLines(
          text = "filed",
          con = file.path(notes, "lib-2020-2029-article-Doe-2021.pdf")
        )
        writeLines(text = "filed", con = file.path(inbox, "same.pdf"))
        writeLines(text = "cites", con = file.path(inbox, "slides.pdf"))
        testthat::local_mocked_bindings(
          .LibText = function(file) {
            "References: 10.1000/known"
          }
        )
        table <- suppressMessages(
          expr = LibInbox(
            path = inbox,
            root = root,
            out = file.path(root, "plan.tsv")
          )
        )
        testthat::expect_identical(
          object = table$action,
          expected = c(
            "duplicate: same bytes as filed",
            "ask: the entry's DOI is in the file, not its title"
          )
        )
      }
    )
    testthat::test_that(
      desc = paste(text, "does not scan a folder that is not there"),
      code = {
        testthat::expect_error(
          object = LibInbox(path = tempfile(), root = tempfile()),
          regexp = "not a folder"
        )
        # a root without the library would make every file new
        inbox <- withr::local_tempdir()
        testthat::expect_error(
          object = LibInbox(path = inbox, root = inbox),
          regexp = "No lib-\\* folder"
        )
      }
    )
  },
  text = "test-rProject-lib-inbox"
)
