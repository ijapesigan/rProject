## ---- test-rProject-latex-word-args-dot
lapply(
  X = 1,
  FUN = function(i,
                 text) {
    testthat::test_that(
      desc = paste(text, "finds a command with its arguments"),
      code = {
        found <- .LatexWordArgs(
          text = "a \\capt{no} \\cap[x]{b {c}} {d}",
          command = "cap",
          n = 2L
        )
        testthat::expect_equal(object = found$optional, expected = "x")
        testthat::expect_equal(object = found$args, expected = c("b {c}", "d"))
        testthat::expect_null(
          object = .LatexWordArgs(text = "a \\capt{no}", command = "cap")
        )
      }
    )
    testthat::test_that(
      desc = paste(text, "replaces each command, and keeps incomplete ones"),
      code = {
        testthat::expect_equal(
          object = .LatexWordReplace(
            text = "\\x{a} and \\x{b}; \\x",
            command = "x",
            fun = function(args) {
              toupper(x = args)
            }
          ),
          expected = "A and B; \\x"
        )
      }
    )
    testthat::test_that(
      desc = paste(text, "splits apa7 lists outside braces"),
      code = {
        testthat::expect_equal(
          object = .LatexWordSplit(x = "1, {1, 3}, {Dept, Univ}"),
          expected = c("1", "1, 3", "Dept, Univ")
        )
      }
    )
    testthat::test_that(
      desc = paste(text, "reads the numbers of the labels"),
      code = {
        aux <- tempfile(fileext = ".aux")
        writeLines(
          text = c(
            "\\relax",
            "\\newlabel{tab:a}{{2}{5}{Title {x}}{table.2}{}}",
            "\\newlabel{tab:a@cref}{{[table][2][]2}{5}}",
            "\\newlabel{eq:b}{{{S1}}{6}}"
          ),
          con = aux
        )
        testthat::expect_equal(
          object = .LatexWordLabels(aux = aux),
          expected = c("tab:a" = "2", "eq:b" = "S1")
        )
        unlink(x = aux)
        testthat::expect_length(object = .LatexWordLabels(aux = aux), n = 0L)
      }
    )
  },
  text = "test-rProject-latex-word-args-dot"
)
