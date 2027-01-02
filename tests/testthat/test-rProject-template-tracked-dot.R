## ---- test-rProject-template-tracked-dot
lapply(
  X = 1,
  FUN = function(i,
                 text) {
    setup <- function(type = "lib",
                      overleaf = "none") {
      root <- .TestProject()
      cat(
        paste0("type <- \"", type, "\"\n"),
        file = file.path(root, ".setup", "scripts", "project.R"),
        append = TRUE
      )
      repo <- file.path(root, ".setup", "repo")
      dir.create(path = repo)
      writeLines(
        text = overleaf,
        con = file.path(repo, "private-overleaf.md")
      )
      root
    }
    put <- function(root, files) {
      for (file in file.path(root, files)) {
        dir.create(
          path = dirname(path = file),
          showWarnings = FALSE,
          recursive = TRUE
        )
        writeLines(text = basename(path = root), con = file)
      }
    }
    url <- paste0(
      "https://www.overleaf.com/project/",
      paste(rep(x = "a", times = 24L), collapse = "")
    )
    testthat::test_that(
      desc = paste(text, "a project without Overleaf drops what make writes"),
      code = {
        root <- setup()
        files <- .TemplateFiles(type = "lib")
        testthat::expect_true(object = .TemplateDropped(path = root))
        kept <- files$path[.TemplateKept(path = root, files = files)]
        testthat::expect_true(object = "Makefile" %in% kept)
        testthat::expect_true(
          object = all(
            basename(path = setdiff(x = kept, y = "Makefile")) == ".gitignore"
          )
        )
        rows <- .ConformManifest(
          path = root,
          template = list(type = "lib", files = files)
        )
        testthat::expect_false(
          object = any(
            rows$rule == "manifest-missing" & rows$class == "fix"
          )
        )
        unlink(x = dirname(path = root), recursive = TRUE)
      }
    )
    testthat::test_that(
      desc = paste(text, "the others keep them"),
      code = {
        files <- .TemplateFiles(type = "lib")
        linked <- setup(overleaf = url)
        shared <- setup()
        put(root = shared, files = ".setup/repo/share-github.md")
        own <- setup(type = "rProject")
        bare <- .TestProject()
        for (root in c(linked, shared, own, bare)) {
          testthat::expect_false(object = .TemplateDropped(path = root))
          testthat::expect_equal(
            object = .TemplateTracked(path = root, private = root),
            expected = character(length = 0L)
          )
          testthat::expect_true(
            object = all(
              .TemplateKept(path = root, files = files)[files$tier == "1"]
            )
          )
          unlink(x = dirname(path = root), recursive = TRUE)
        }
      }
    )
    testthat::test_that(
      desc = paste(text, "the log lists them under Delete, and only them"),
      code = {
        root <- setup()
        private <- file.path(dirname(path = root), "private")
        made <- c(
          ".setup/latex/preamble/preamble.tex",
          ".setup/load/load.R",
          "latexmkrc",
          "project.Rproj"
        )
        mine <- c(
          ".gitignore",
          ".setup/latex/bib/bib.bib",
          ".setup/latex/bib/lib-a.bib",
          ".setup/notes/pdf/lib-a.pdf",
          "Makefile"
        )
        put(root = root, files = c(made, mine))
        put(root = private, files = c(made, mine))
        # one that only the repository has was not written here: it stays
        put(root = private, files = ".setup/latex/notes.Rtex")
        testthat::expect_equal(
          object = .TemplateTracked(path = root, private = private),
          expected = made
        )
        section <- .LogSection(path = root, private = private, log = "a.md")
        delete <- section[
          seq(
            from = which(x = section == "### Delete"),
            to = length(x = section)
          )
        ]
        testthat::expect_true(object = all(paste("-", made) %in% delete))
        testthat::expect_false(object = any(paste("-", mine) %in% delete))
        testthat::expect_equal(
          object = sum(section %in% paste("-", made)),
          expected = length(x = made)
        )
        # once they are gone there, nothing is listed or compared
        unlink(x = file.path(private, made))
        testthat::expect_length(
          object = .TemplateTracked(path = root, private = private),
          n = 0L
        )
        testthat::expect_false(
          object = any(
            made %in% names(x = .VerifyChanges(path = root, private = private))
          )
        )
        unlink(x = dirname(path = root), recursive = TRUE)
      }
    )
  },
  text = "test-rProject-template-tracked-dot"
)
