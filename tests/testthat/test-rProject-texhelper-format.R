## ---- test-rProject-texhelper-format
lapply(
  X = 1,
  FUN = function(i,
                 text) {
    tools_folder <- system.file(
      "template",
      "common",
      "dot-setup",
      "r-miscellaneous",
      "texHelper",
      package = "rProject"
    )
    testthat::skip_if(condition = !nzchar(x = tools_folder))
    env <- new.env()
    for (file in list.files(path = tools_folder, full.names = TRUE)) {
      sys.source(file = file, envir = env)
    }
    testthat::test_that(
      desc = paste(text, ".FormatNum defaults, separators, -0, missing"),
      code = {
        testthat::expect_identical(
          object = env$.FormatNum(x = c(0.5, -0.25, 12.3456)),
          expected = c(".50", "-.25", "12.35")
        )
        testthat::expect_identical(
          object = env$.FormatNum(x = 75404.2, digits = 0, big = "text"),
          expected = "75,404"
        )
        testthat::expect_identical(
          object = env$.FormatNum(
            x = 1746.214,
            digits = 2,
            nozero = FALSE,
            big = "math"
          ),
          expected = "1{,}746.21"
        )
        testthat::expect_identical(
          object = env$.FormatNum(x = -0.0002, digits = 3),
          expected = ".000"
        )
        testthat::expect_identical(
          object = env$.FormatNum(x = c(1, NA)),
          expected = c("1.00", "NA")
        )
        testthat::expect_identical(
          object = env$.FormatNum(x = NULL, missing = "??"),
          expected = "??"
        )
      }
    )
    testthat::test_that(
      desc = paste(text, ".FormatP and .FormatCi"),
      code = {
        testthat::expect_identical(
          object = env$.FormatP(p = 0.0352),
          expected = "= .035"
        )
        testthat::expect_identical(
          object = env$.FormatP(p = 1e-5),
          expected = "< .001"
        )
        testthat::expect_identical(
          object = env$.FormatP(p = NA, missing = "= ??"),
          expected = "= ??"
        )
        testthat::expect_identical(
          object = env$.FormatCi(lower = -0.0661, upper = -0.0023, digits = 3),
          expected = "[-.066, -.002]"
        )
      }
    )
    testthat::test_that(
      desc = paste(text, ".Stars and .StarsPad"),
      code = {
        testthat::expect_identical(
          object = vapply(
            X = c(0.2, 0.03, 0.005, 0.0001),
            FUN = function(p) {
              env$.Stars(p = p)
            },
            FUN.VALUE = character(length = 1)
          ),
          expected = c("", "^{\\ast}", "^{\\ast\\ast}", "^{\\ast\\ast\\ast}")
        )
        testthat::expect_identical(
          object = vapply(
            X = c(0.2, 0.03, 0.005, 0.0001),
            FUN = function(p) {
              env$.StarsPad(p = p)
            },
            FUN.VALUE = character(length = 1)
          ),
          expected = c(
            "\\phantom{^{\\ast\\ast\\ast}}",
            "^{\\ast\\phantom{\\ast\\ast}}",
            "^{\\ast\\ast\\phantom{\\ast}}",
            "^{\\ast\\ast\\ast}"
          )
        )
      }
    )
    testthat::test_that(
      desc = paste(text, ".NumberWords and .IsMissingValue"),
      code = {
        testthat::expect_identical(
          object = env$.NumberWords(n = 5),
          expected = "five"
        )
        testthat::expect_identical(
          object = env$.NumberWords(n = 4, capital = TRUE),
          expected = "Four"
        )
        testthat::expect_identical(
          object = env$.NumberWords(n = 1474),
          expected = "1,474"
        )
        testthat::expect_true(object = env$.IsMissingValue(x = NULL))
        testthat::expect_true(object = env$.IsMissingValue(x = c(1, 2)))
        testthat::expect_true(object = env$.IsMissingValue(x = "a"))
        testthat::expect_false(object = env$.IsMissingValue(x = 0.5))
      }
    )
    testthat::test_that(
      desc = paste(text, ".InlineMissing sets the hook only without results"),
      code = {
        old <- knitr::knit_hooks$get(name = "evaluate.inline")
        env$.InlineMissing(values = list(a = 1))
        testthat::expect_identical(
          object = knitr::knit_hooks$get(name = "evaluate.inline"),
          expected = old
        )
        env$.InlineMissing(values = NULL)
        testthat::expect_identical(
          object = knitr::knit_hooks$get(
            name = "evaluate.inline"
          )(code = "1 + 1"),
          expected = "??"
        )
        knitr::knit_hooks$set(evaluate.inline = old)
      }
    )
  },
  text = "test-rProject-texhelper-format"
)
