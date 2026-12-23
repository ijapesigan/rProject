## ---- test-rProject-grant-refs
lapply(
  X = 1,
  FUN = function(i,
                 text) {
    path <- tempfile(pattern = "grant")
    latex <- file.path(path, ".setup", "latex")
    dir.create(path = file.path(latex, "bib"), recursive = TRUE)
    writeLines(
      text = c(
        "Known \\parencite{b2020, a2019} and \\textcite[p.~3]{c2021}.",
        "50\\% of \\parencite[see][]{d2022} % \\parencite{commented}"
      ),
      con = file.path(latex, "research-strategy.Rtex")
    )
    writeLines(
      text = "\\nocite{a2019}",
      con = file.path(latex, "other.tex")
    )
    entries <- paste0(
      "@article{",
      c("a2019", "b2020", "c2021"),
      ",\n  title = {A}\n}"
    )
    bib <- file.path(latex, "bib", "bib.bib")
    writeLines(text = entries, con = bib)
    refs <- file.path(latex, "bib", "grant-refs.tex")
    testthat::test_that(
      desc = paste(text, "collects the keys and names the unknown ones"),
      code = {
        testthat::expect_warning(
          object = {
            keys <- suppressMessages(expr = GrantRefs(path = path))
          },
          regexp = "d2022"
        )
        testthat::expect_equal(
          object = keys,
          expected = c("a2019", "b2020", "c2021", "d2022")
        )
        testthat::expect_equal(
          object = readLines(con = refs)[-1],
          expected = paste0("\\nocite{", keys, "}")
        )
      }
    )
    testthat::test_that(
      desc = paste(text, "leaves an unchanged list alone"),
      code = {
        cat("@book{d2022,\n}\n", file = bib, append = TRUE)
        old <- as.POSIXct(x = "2020-01-01")
        Sys.setFileTime(path = refs, time = old)
        testthat::expect_no_warning(
          object = suppressMessages(expr = GrantRefs(path = path))
        )
        testthat::expect_equal(
          object = as.numeric(x = file.mtime(refs)),
          expected = as.numeric(x = old)
        )
      }
    )
    unlink(x = path, recursive = TRUE)
  },
  text = "test-rProject-grant-refs"
)
