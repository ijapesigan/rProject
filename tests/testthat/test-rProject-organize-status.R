## ---- test-rProject-organize-status
lapply(
  X = 1,
  FUN = function(i,
                 text) {
    testthat::test_that(
      desc = paste(text, "lists the open items of the tables"),
      code = {
        root <- .TestProject(description = FALSE)
        writeLines(
          text = c(
            "item\tstate\tnext\tupdated\tjournal",
            "manA\tsubmitted\twait for reviews\t2026-12-01\tPM",
            "manB\tdone\t\t2026-11-01\tMBR",
            "manC\tRevision \tanswer reviewers\t\tSEM"
          ),
          con = file.path(root, "tracker.tsv")
        )
        # not a tracker: other columns first
        writeLines(
          text = c("date\tfile", "2026-12-14\ta.pdf"),
          con = file.path(root, "filed.tsv")
        )
        out <- suppressMessages(expr = OrganizeStatus(path = root))
        testthat::expect_equal(object = out$item, expected = c("manA", "manC"))
        testthat::expect_equal(
          object = names(x = out),
          expected = c("table", "item", "state", "next", "updated")
        )
        testthat::expect_true(object = all(out$table == "tracker.tsv"))
        testthat::expect_message(
          object = OrganizeStatus(path = root),
          regexp = "tracker.tsv: manA \\[submitted\\] wait for reviews"
        )
        unlink(x = file.path(root, "tracker.tsv"))
        testthat::expect_message(
          object = out <- OrganizeStatus(path = root),
          regexp = "No open items"
        )
        testthat::expect_equal(object = nrow(x = out), expected = 0L)
        unlink(x = dirname(path = root), recursive = TRUE)
      }
    )
  },
  text = "test-rProject-organize-status"
)
