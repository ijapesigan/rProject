## ---- test-rProject-conform-sim-move-dot
lapply(
  X = 1,
  FUN = function(i,
                 text) {
    testthat::test_that(
      desc = paste(text, "flags a mover, job, or split that differs"),
      code = {
        root <- .TestProject()
        template <- list(
          root = system.file("template", package = "rProject")
        )
        files <- c("sim-move.sh", "sim-move-job.sh", "sim-split.sh")
        sources <- file.path(template$root, "once", files)
        testthat::skip_if_not(condition = all(file.exists(sources)))
        dir.create(path = file.path(root, ".sim"))
        # no copy: nothing to flag, in a "man" project without
        # .sim/README.md and in a simulation (make project writes them there)
        testthat::expect_equal(
          object = nrow(x = .ConformSimMove(path = root, template = template)),
          expected = 0L
        )
        writeLines(
          text = "# Simulation",
          con = file.path(root, ".sim", "README.md")
        )
        testthat::expect_equal(
          object = nrow(x = .ConformSimMove(path = root, template = template)),
          expected = 0L
        )
        unlink(x = file.path(root, ".sim", "README.md"))
        # a copy is compared, with or without .sim/README.md
        file.copy(from = sources, to = file.path(root, ".sim", files))
        testthat::expect_equal(
          object = nrow(x = .ConformSimMove(path = root, template = template)),
          expected = 0L
        )
        # the job's own memory and time are not a difference
        job <- file.path(root, ".sim", "sim-move-job.sh")
        own <- sub(
          pattern = "^#SBATCH --mem=.*$",
          replacement = "#SBATCH --mem=16G",
          x = readLines(con = job)
        )
        own <- sub(
          pattern = "^#SBATCH --time=.*$",
          replacement = "#SBATCH --time=24:00:00",
          x = own
        )
        testthat::expect_true(object = any(own != readLines(con = job)))
        writeLines(text = own, con = job)
        testthat::expect_equal(
          object = nrow(x = .ConformSimMove(path = root, template = template)),
          expected = 0L
        )
        # any other line of the job is
        writeLines(text = c(own, "#SBATCH --qos=own"), con = job)
        rows <- .ConformSimMove(path = root, template = template)
        testthat::expect_equal(
          object = rows$file,
          expected = ".sim/sim-move-job.sh"
        )
        testthat::expect_equal(object = rows$class, expected = "decide")
        testthat::expect_equal(object = rows$rule, expected = "sim-move")
        # and so is any change of the mover or the split
        for (file in c("sim-move.sh", "sim-split.sh")) {
          cat(
            "echo more\n",
            file = file.path(root, ".sim", file),
            append = TRUE
          )
        }
        testthat::expect_equal(
          object = .ConformSimMove(path = root, template = template)$file,
          expected = file.path(".sim", files)
        )
        unlink(x = dirname(path = root), recursive = TRUE)
      }
    )
    testthat::test_that(
      desc = paste(text, "the scripts follow the shell rules"),
      code = {
        once <- system.file("template", "once", package = "rProject")
        files <- file.path(
          once,
          c("sim-move.sh", "sim-move-job.sh", "sim-split.sh")
        )
        testthat::skip_if_not(condition = all(file.exists(files)))
        for (file in files) {
          lines <- readLines(con = file, warn = FALSE)
          testthat::expect_equal(
            object = lines[1],
            expected = "#!/usr/bin/env bash"
          )
          testthat::expect_true(
            object = "set -Eeuo pipefail" %in% lines
          )
          # no Slurm account, and no user's folder, in a template
          testthat::expect_false(
            object = any(
              grepl(pattern = "--account|^#SBATCH\\s+-A\\b", x = lines)
            )
          )
          testthat::expect_false(
            object = any(grepl(pattern = "ibp5092", x = lines, fixed = TRUE))
          )
        }
      }
    )
  },
  text = "test-rProject-conform-sim-move-dot"
)
