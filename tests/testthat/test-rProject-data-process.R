## ---- test-rProject-data-process
lapply(
  X = 1,
  FUN = function(i,
                 text) {
    root <- .TestProject()
    dir <- file.path(root, ".setup", "data-process")
    dir.create(path = dir, recursive = TRUE)
    out <- file.path(dir, "out.Rds")
    writeLines(
      text = paste0("saveRDS(1, ", deparse(expr = out), ")"),
      con = file.path(dir, "data-process-001.R")
    )
    testthat::test_that(
      desc = paste(text, "sources the data-process scripts"),
      code = {
        DataProcess(path = root)
        testthat::expect_equal(object = readRDS(file = out), expected = 1)
      }
    )
    testthat::test_that(
      desc = paste(text, "with clean = TRUE removes old .Rds before running"),
      code = {
        stale <- file.path(dir, "stale.Rds")
        saveRDS(object = 0, file = stale)
        DataProcess(path = root, clean = TRUE)
        testthat::expect_false(object = file.exists(stale))
        testthat::expect_true(object = file.exists(out))
      }
    )
    testthat::test_that(
      desc = paste(text, "leaves not-run/ alone"),
      code = {
        skipped <- file.path(dir, "not-run")
        results <- file.path(dir, "results")
        dir.create(path = skipped)
        dir.create(path = results)
        never <- file.path(skipped, "never.Rds")
        kept <- file.path(skipped, "kept.Rds")
        writeLines(
          text = paste0("saveRDS(1, ", deparse(expr = never), ")"),
          con = file.path(skipped, "data-process-002.R")
        )
        saveRDS(object = 0, file = kept)
        generated <- file.path(results, "table.txt")
        ignore <- file.path(results, ".gitignore")
        writeLines(text = "old", con = generated)
        writeLines(text = "*", con = ignore)
        testthat::expect_message(
          object = DataProcess(path = root, clean = TRUE),
          regexp = "data-process: 1 script\\(s\\) in not-run/ left out"
        )
        testthat::expect_false(object = file.exists(never))
        testthat::expect_true(object = file.exists(kept))
        testthat::expect_true(object = file.exists(out))
        testthat::expect_false(object = file.exists(generated))
        testthat::expect_true(object = file.exists(ignore))
        writeLines(text = "old", con = generated)
        suppressMessages(expr = DataProcess(path = root))
        testthat::expect_true(object = file.exists(generated))
      }
    )
    unlink(x = dirname(path = root), recursive = TRUE)
  },
  text = "test-rProject-data-process"
)
