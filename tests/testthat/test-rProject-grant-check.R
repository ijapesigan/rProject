## ---- test-rProject-grant-check
lapply(
  X = 1,
  FUN = function(i,
                 text) {
    testthat::skip_on_cran()
    testthat::skip_if_not_installed(pkg = "pdftools")
    path <- tempfile(pattern = "grant")
    grant <- file.path(path, ".setup", "grant")
    pdf <- file.path(path, ".setup", "latex", "pdf")
    dir.create(path = file.path(grant, "forms"), recursive = TRUE)
    dir.create(path = pdf, recursive = TRUE)
    dcf <- c(
      "Application: new",
      "Due: 2027-02-16",
      "Due-Internal: 2027-02-09",
      "Direct-Costs-Year-1: 150,000",
      "Direct-Costs-Year-2: 125000",
      "Cap-Year: 200000",
      "Cap-Total: 275000"
    )
    writeLines(text = dcf, con = file.path(grant, "grant.dcf"))
    file.copy(
      from = system.file(
        "template",
        "once",
        "grant-nih",
        "dot-setup",
        "grant",
        "limits.tsv",
        package = "rProject"
      ),
      to = grant
    )
    # a PDF drawn by R: `lines` lines of `words`, `step` inches apart
    draw <- function(file,
                     lines = 3,
                     pages = 1,
                     size = 12,
                     left = 1,
                     step = 0.2,
                     width = 8.5,
                     words = "Some words of a grant") {
      grDevices::pdf(
        file = file.path(pdf, file),
        width = width,
        height = 11,
        pointsize = 12
      )
      for (page in seq_len(length.out = pages)) {
        graphics::par(mai = rep(x = 0, times = 4))
        graphics::plot.new()
        graphics::plot.window(
          xlim = c(0, width),
          ylim = c(11, 0),
          xaxs = "i",
          yaxs = "i"
        )
        graphics::text(
          x = left,
          y = 1 + step * seq_len(length.out = lines),
          labels = words,
          adj = 0,
          cex = size / 12
        )
      }
      grDevices::dev.off()
    }
    check <- function() {
      out <- suppressMessages(
        expr = GrantCheck(path = path, today = as.Date(x = "2027-02-01"))
      )
      # R's pdf() does not embed its fonts
      out[out$detail != "a font is not embedded", ]
    }
    found <- function(out,
                      attachment,
                      status,
                      pattern) {
      any(
        out$attachment == attachment & out$status == status &
          grepl(pattern = pattern, x = out$detail)
      )
    }
    testthat::test_that(
      desc = paste(text, "missing attachments, dates, and budget"),
      code = {
        out <- check()
        testthat::expect_true(
          object = found(out, "specific-aims", "error", "missing")
        )
        testthat::expect_true(
          object = found(out, "introduction", "none", "not included")
        )
        testthat::expect_true(object = found(out, "Due", "ok", "15 days left"))
        testthat::expect_true(
          object = found(out, "Direct-Costs", "ok", "275,000")
        )
        testthat::expect_error(
          object = suppressMessages(
            expr = GrantCheck(path = path, error = TRUE)
          ),
          regexp = "errors"
        )
      }
    )
    testthat::test_that(
      desc = paste(text, "limits of pages, lines, and sentences"),
      code = {
        draw(file = "specific-aims.pdf", pages = 2)
        draw(file = "project-summary.pdf", lines = 31)
        draw(
          file = "project-narrative.pdf",
          lines = 4,
          words = "One sentence here."
        )
        draw(file = "research-strategy.pdf", pages = 6)
        draw(file = "introduction.pdf")
        draw(file = "equipment.pdf", words = "[To be written]")
        out <- check()
        testthat::expect_true(
          object = found(out, "specific-aims", "error", "2 of 1 pages")
        )
        testthat::expect_true(
          object = found(out, "project-summary", "error", "31 of 30 lines")
        )
        testthat::expect_true(
          object = found(
            out,
            "project-narrative",
            "warning",
            "4 of 3 sentences"
          )
        )
        testthat::expect_true(
          object = found(out, "introduction", "error", "not allowed")
        )
        testthat::expect_true(
          object = found(out, "equipment", "error", "to be written")
        )
        strategy <- out$attachment == "research-strategy"
        testthat::expect_false(
          object = any(
            grepl(
              pattern = "pages|edge|below|per inch",
              x = out$detail[strategy & out$status != "ok"]
            )
          )
        )
      }
    )
    testthat::test_that(
      desc = paste(text, "a resubmission needs its introduction"),
      code = {
        writeLines(
          text = sub(pattern = "new", replacement = "resubmission", x = dcf),
          con = file.path(grant, "grant.dcf")
        )
        out <- check()
        testthat::expect_false(
          object = found(out, "introduction", "error", "not allowed")
        )
        unlink(x = file.path(pdf, "introduction.pdf"))
        testthat::expect_true(
          object = found(check(), "introduction", "error", "missing")
        )
      }
    )
    testthat::test_that(
      desc = paste(text, "margins, sizes, spacing, and paper"),
      code = {
        draw(file = "facilities.pdf", left = 0.2)
        draw(file = "equipment.pdf", size = 9)
        draw(file = "bibliography.pdf", lines = 10, step = 0.14)
        draw(file = "consortium.pdf", width = 10)
        out <- check()
        testthat::expect_true(
          object = found(out, "facilities", "warning", "edge on page 1")
        )
        testthat::expect_true(
          object = found(out, "equipment", "warning", "below 11 points")
        )
        testthat::expect_true(
          object = found(out, "bibliography", "warning", "lines per inch")
        )
        testthat::expect_true(
          object = found(out, "consortium", "error", "letter paper")
        )
      }
    )
    testthat::test_that(
      desc = paste(text, "file names, unknown files, and the caps"),
      code = {
        draw(file = "notes.pdf")
        file.create(file.path(grant, "forms", "biosketch & more.pdf"))
        writeLines(
          text = c(dcf[1:3], "Direct-Costs-Year-1: 210000", dcf[5:7]),
          con = file.path(grant, "grant.dcf")
        )
        out <- check()
        testthat::expect_true(
          object = found(out, "notes.pdf", "warning", "limits.tsv")
        )
        testthat::expect_true(
          object = found(out, "biosketch & more.pdf", "error", "file name")
        )
        testthat::expect_true(
          object = found(
            out,
            "Direct-Costs",
            "error",
            "210,000 in one year.*335,000 in total"
          )
        )
      }
    )
    testthat::test_that(
      desc = paste(text, "a PDF older than its source, and one not readable"),
      code = {
        rtex <- file.path(path, ".setup", "latex", "facilities.Rtex")
        writeLines(text = "x", con = rtex)
        Sys.setFileTime(path = rtex, time = Sys.time() + 60)
        writeLines(text = "not a PDF", con = file.path(pdf, "equipment.pdf"))
        out <- check()
        testthat::expect_true(
          object = found(out, "facilities", "warning", "older than")
        )
        testthat::expect_true(
          object = found(out, "equipment", "error", "encrypted")
        )
      }
    )
    testthat::test_that(
      desc = paste(text, "stops outside a grant project"),
      code = {
        testthat::expect_error(
          object = GrantCheck(path = tempfile()),
          regexp = "Not found"
        )
      }
    )
    unlink(x = path, recursive = TRUE)
  },
  text = "test-rProject-grant-check"
)
