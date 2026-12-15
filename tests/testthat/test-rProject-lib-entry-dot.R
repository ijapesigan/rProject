## ---- test-rProject-lib-entry-dot
lapply(
  X = 1,
  FUN = function(i,
                 text) {
    testthat::skip_on_cran()
    testthat::test_that(
      desc = paste(text, "cleans Crossref's records"),
      code = {
        entry <- .LibEntry(
          record = list(
            type = "book",
            title = list("Models\n   of <i>change</i> &amp; time"),
            author = list(
              list(family = "MAGNUS"),
              list(family = "MAGNUS")
            ),
            issued = list(`date-parts` = list(list(2019))),
            issue = "2019",
            `edition-number` = "1",
            publisher = "Wiley &amp; Sons",
            abstract = "Text."
          )
        )
        testthat::expect_identical(object = entry$key, expected = "Magnus-2019")
        testthat::expect_identical(
          object = unname(obj = entry$fields["author"]),
          expected = "Magnus"
        )
        testthat::expect_identical(
          object = unname(obj = entry$fields["title"]),
          expected = "Models of change \\& time"
        )
        testthat::expect_identical(
          object = unname(obj = entry$fields["publisher"]),
          expected = "Wiley \\& Sons"
        )
        testthat::expect_false(
          object = any(c("number", "edition") %in% names(x = entry$fields))
        )
      }
    )
  },
  text = "test-rProject-lib-entry-dot"
)
