## ---- test-rProject-verify-byproducts-dot
lapply(
  X = 1,
  FUN = function(i,
                 text) {
    testthat::skip_if(condition = Sys.which(names = "git") == "")
    write <- function(root, file, text = "x") {
      dir.create(
        path = dirname(path = file.path(root, file)),
        showWarnings = FALSE,
        recursive = TRUE
      )
      writeLines(text = text, con = file.path(root, file))
    }
    root <- tempfile(pattern = "byproducts")
    path <- file.path(root, "project")
    private <- file.path(root, "private")
    write(
      root = path,
      file = ".gitignore",
      text = c("doc/*.aux", "doc/*.log", "doc/*.synctex.gz", ".setup/ai/")
    )
    write(root = path, file = ".setup/scripts/project.R", text = "x <- 1")
    write(root = private, file = ".setup/scripts/project.R", text = "x <- 1")
    # the document, its build files, and a build file that is not ignored
    for (file in c("d.tex", "d.aux", "d.log", "d.synctex.gz", "d.toc")) {
      write(root = path, file = file.path("doc", file))
    }
    write(root = private, file = "doc/d.tex")
    # ignored, with the extension, but next to no LaTeX source: a result
    write(root = path, file = "doc/model.log")
    # ignored and private: sent
    write(root = path, file = ".setup/ai/handoff.md")
    testthat::test_that(
      desc = paste(text, "names the ignored build files next to a source"),
      code = {
        files <- list.files(
          path = path,
          all.files = TRUE,
          recursive = TRUE,
          no.. = TRUE
        )
        testthat::expect_setequal(
          object = .VerifyByproducts(path = path, files = files),
          expected = c("doc/d.aux", "doc/d.log", "doc/d.synctex.gz")
        )
        testthat::expect_setequal(
          object = .VerifyIgnored(path = path, files = files),
          expected = c(
            "doc/d.aux", "doc/d.log", "doc/d.synctex.gz", "doc/model.log",
            ".setup/ai/handoff.md"
          )
        )
        testthat::expect_length(
          object = .VerifyByproducts(
            path = path,
            files = character(length = 0L)
          ),
          n = 0L
        )
        # no source next to them, and no root .gitignore: none
        testthat::expect_length(
          object = .VerifyByproducts(path = root, files = files),
          n = 0L
        )
        testthat::expect_length(
          object = .VerifyIgnored(path = root, files = files),
          n = 0L
        )
      }
    )
    testthat::test_that(
      desc = paste(text, ".VerifyChanges() does not list them as new"),
      code = {
        out <- .VerifyChanges(path = path, private = private)
        testthat::expect_false(
          object = any(
            c("doc/d.aux", "doc/d.log", "doc/d.synctex.gz") %in% names(x = out)
          )
        )
        # not ignored, no source next to it, private: listed as before
        testthat::expect_true(
          object = all(
            c("doc/d.toc", "doc/model.log", ".setup/ai/handoff.md") %in%
              names(x = out)
          )
        )
        # one that the private repository has is compared as before
        write(root = private, file = "doc/d.aux", text = "old")
        out <- .VerifyChanges(path = path, private = private)
        testthat::expect_equal(
          object = unname(obj = out["doc/d.aux"]),
          expected = "different"
        )
        unlink(x = file.path(path, "doc", "d.aux"))
        out <- .VerifyChanges(path = path, private = private)
        testthat::expect_equal(
          object = unname(obj = out["doc/d.aux"]),
          expected = "missing locally"
        )
      }
    )
    testthat::test_that(
      desc = paste(text, "claude.txt is listed only where it is tracked"),
      code = {
        listed <- function() {
          ".setup/notes/claude.txt" %in%
            names(x = .VerifyChanges(path = path, private = private))
        }
        # not in the private repository: never a new file
        write(root = path, file = ".setup/notes/claude.txt", text = "resume")
        testthat::expect_false(object = listed())
        # in the private repository: compared as any other file
        write(root = private, file = ".setup/notes/claude.txt", text = "old")
        testthat::expect_equal(
          object = unname(
            obj = .VerifyChanges(
              path = path,
              private = private
            )[".setup/notes/claude.txt"]
          ),
          expected = "different"
        )
        write(root = private, file = ".setup/notes/claude.txt", text = "resume")
        testthat::expect_false(object = listed())
        # the type does not matter
        unlink(x = file.path(private, ".setup", "notes", "claude.txt"))
        write(
          root = path,
          file = ".setup/scripts/project.R",
          text = "type <- \"infra\""
        )
        write(
          root = private,
          file = ".setup/scripts/project.R",
          text = "type <- \"infra\""
        )
        testthat::expect_false(object = listed())
      }
    )
    unlink(x = root, recursive = TRUE)
  },
  text = "test-rProject-verify-byproducts-dot"
)
