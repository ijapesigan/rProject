## ---- test-rProject-lib-inbox-file
lapply(
  X = 1,
  FUN = function(i,
                 text) {
    testthat::skip_on_cran()
    testthat::test_that(
      desc = paste(text, "copies an approved full text once, and only then"),
      code = {
        root <- tempfile(pattern = "file root ")
        repo <- "lib-2020-2029-article"
        bib <- file.path(root, repo, ".setup", "latex", "bib")
        inbox <- file.path(root, "inbox")
        dir.create(path = bib, recursive = TRUE)
        dir.create(path = inbox)
        writeLines(
          text = c(
            "@Article{Doe-2021,",
            "  author = {Jane Doe},",
            "  date = {2021},",
            "  journaltitle = {Journal},",
            "  title = {Title},",
            "}"
          ),
          con = file.path(bib, paste0(repo, "-Doe-2021.bib"))
        )
        writeLines(text = "full text", con = file.path(inbox, "a.pdf"))
        plan <- data.frame(
          file = c("a.pdf", "../a.pdf", "a.pdf"),
          identifier = "",
          action = c("full text", "full text", "ask: not identified"),
          repository = repo,
          key = "Doe-2021",
          questions = ""
        )
        target <- file.path(
          root,
          repo,
          ".setup",
          "notes",
          "pdf",
          paste0(repo, "-Doe-2021.pdf")
        )
        dry <- suppressMessages(
          expr = LibInboxFile(path = inbox, root = root, plan = plan)
        )
        testthat::expect_identical(
          object = dry$status[1],
          expected = "would be filed"
        )
        testthat::expect_false(object = file.exists(target))
        done <- suppressMessages(
          expr = LibInboxFile(
            path = inbox,
            root = root,
            plan = plan,
            write = TRUE
          )
        )
        testthat::expect_identical(object = nrow(x = done), expected = 2L)
        testthat::expect_identical(object = done$status[1], expected = "filed")
        testthat::expect_match(object = done$status[2], regexp = "^failed")
        testthat::expect_true(object = file.exists(target))
        testthat::expect_true(object = file.exists(file.path(inbox, "a.pdf")))
        # another file is never overwritten
        writeLines(text = "other", con = file.path(inbox, "a.pdf"))
        again <- suppressMessages(
          expr = LibInboxFile(
            path = inbox,
            root = root,
            plan = plan[1, ],
            write = TRUE
          )
        )
        testthat::expect_match(object = again$status, regexp = "^not copied")
      }
    )
  },
  text = "test-rProject-lib-inbox-file"
)
