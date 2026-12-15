## ---- test-rProject-lib-identify-dot
lapply(
  X = 1,
  FUN = function(i,
                 text) {
    testthat::skip_on_cran()
    testthat::test_that(
      desc = paste(text, "reads DOIs, arXiv ids, and ISBNs"),
      code = {
        testthat::local_mocked_bindings(
          .LibText = function(file) {
            paste(
              "(doi: 10.1000/abc(1)x). See 10.1000/cited;",
              "arXiv:2103.01600v2 ISBN 978-3-030-82965-0 ISBN 978-3-030-82965-1"
            )
          }
        )
        found <- .LibIdentify(file = "work.pdf")
        testthat::expect_identical(
          object = found$doi,
          expected = "10.1000/abc(1)x"
        )
        testthat::expect_identical(
          object = found$other,
          expected = "10.1000/cited"
        )
        testthat::expect_identical(
          object = found$arxiv,
          expected = "2103.01600"
        )
        testthat::expect_identical(
          object = found$isbn,
          expected = "9783030829650"
        )
      }
    )
  },
  text = "test-rProject-lib-identify-dot"
)
