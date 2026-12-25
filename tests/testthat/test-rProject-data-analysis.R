## ---- test-rProject-data-analysis
lapply(
  X = 1,
  FUN = function(i,
                 text) {
    root <- .TestProject()
    process <- file.path(root, ".setup", "data-process")
    analysis <- file.path(root, ".setup", "data-analysis")
    dir.create(path = process, recursive = TRUE)
    dir.create(path = analysis, recursive = TRUE)
    processed <- file.path(process, "processed.Rds")
    result <- file.path(analysis, "result.Rds")
    writeLines(
      text = paste0("saveRDS(2, ", deparse(expr = processed), ")"),
      con = file.path(process, "data-process-001.R")
    )
    writeLines(
      text = paste0(
        "saveRDS(readRDS(",
        deparse(
          expr = processed
        ),
        ") * 3, ",
        deparse(expr = result),
        ")"
      ),
      con = file.path(analysis, "data-analysis-001.R")
    )
    testthat::test_that(
      desc = paste(text, "runs data-process first, then data-analysis"),
      code = {
        DataAnalysis(path = root)
        testthat::expect_equal(object = readRDS(file = result), expected = 6)
      }
    )
    testthat::test_that(
      desc = paste(text, "with clean = TRUE removes old .Rds in both folders"),
      code = {
        stale <- file.path(analysis, "stale.Rds")
        saveRDS(object = 0, file = stale)
        DataAnalysis(path = root, clean = TRUE)
        testthat::expect_false(object = file.exists(stale))
        testthat::expect_equal(object = readRDS(file = result), expected = 6)
      }
    )
    testthat::test_that(
      desc = paste(text, "leaves not-run/ alone"),
      code = {
        skipped <- file.path(analysis, "models", "not-run")
        dir.create(path = skipped, recursive = TRUE)
        never <- file.path(skipped, "never.Rds")
        kept <- file.path(skipped, "kept.Rds")
        writeLines(
          text = paste0("saveRDS(1, ", deparse(expr = never), ")"),
          con = file.path(skipped, "data-analysis-002.R")
        )
        saveRDS(object = 0, file = kept)
        stale <- file.path(analysis, "stale.Rds")
        saveRDS(object = 0, file = stale)
        testthat::expect_message(
          object = DataAnalysis(path = root, clean = TRUE),
          regexp = "data-analysis: 1 script\\(s\\) in not-run/ left out"
        )
        testthat::expect_false(object = file.exists(never))
        testthat::expect_true(object = file.exists(kept))
        testthat::expect_false(object = file.exists(stale))
        testthat::expect_equal(object = readRDS(file = result), expected = 6)
      }
    )
    unlink(x = dirname(path = root), recursive = TRUE)
  },
  text = "test-rProject-data-analysis"
)
