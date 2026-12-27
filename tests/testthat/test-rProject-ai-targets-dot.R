## ---- test-rProject-ai-targets-dot
lapply(
  X = 1,
  FUN = function(i,
                 text) {
    agents <- .AITemplate(file = "agents.md")
    project <- function(makefile = NULL) {
      root <- file.path(tempfile(pattern = "targets"), "project")
      dir.create(path = root, recursive = TRUE)
      if (!is.null(x = makefile)) {
        writeLines(text = makefile, con = file.path(root, "Makefile"))
      }
      root
    }
    rows <- function(x) {
      x <- x[grepl(pattern = "^\\| `make ", x = x)]
      sub(
        pattern = "^\\| `make ([A-Za-z0-9_.-]+)[ `].*$",
        replacement = "\\1",
        x = x
      )
    }
    all_row <- function(x) {
      x[startsWith(x = x, prefix = "| `make all` |")]
    }
    testthat::test_that(
      desc = paste(text, "keeps every row for a package"),
      code = {
        testthat::expect_identical(
          object = .AITargets(
            text = agents,
            path = project(),
            type = "package"
          ),
          expected = agents
        )
        testthat::expect_identical(
          object = .AITargets(
            text = agents,
            path = project(),
            type = c("manuscript", "simulation")
          ),
          expected = agents
        )
      }
    )
    testthat::test_that(
      desc = paste(text, "drops the rows a docker project does not have"),
      code = {
        # the rows of a manuscript, where AI() puts them
        extra <- c(
          "| `make latex` | knit and compile the manuscript |",
          "| `make pdf` | a clean LaTeX build |"
        )
        at <- which(x = agents == "{{targets}}")[1]
        filled <- c(
          agents[seq_len(length.out = at - 1L)],
          extra,
          agents[-seq_len(length.out = at)]
        )
        out <- .AITargets(
          text = filled,
          path = project(),
          type = "container"
        )
        testthat::expect_false(
          object = any(
            c(
              "test",
              "word",
              "wordpull",
              "linked",
              "latex",
              "pdf",
              "pkgdown",
              "quarto",
              "coverage"
            ) %in% rows(x = out)
          )
        )
        testthat::expect_true(
          object = all(
            c("all", "lint", "send", "auto", "release", "project") %in%
              rows(x = out)
          )
        )
        testthat::expect_identical(
          object = all_row(x = out),
          expected = "| `make all` | project, lint, build, docs |"
        )
        # the lines outside the table stay
        testthat::expect_identical(
          object = out[!grepl(pattern = "^\\| `make ", x = out)],
          expected = filled[!grepl(pattern = "^\\| `make ", x = filled)]
        )
      }
    )
    testthat::test_that(
      desc = paste(text, "writes the table of an infra project"),
      code = {
        out <- .AITargets(text = agents, path = project(), type = "infra")
        testthat::expect_identical(
          object = setdiff(x = rows(x = agents), y = rows(x = out)),
          expected = c("test", "word", "submitted", "wordpull", "linked")
        )
        testthat::expect_identical(
          object = all_row(x = out),
          expected = "| `make all` | project, pkg, lint |"
        )
      }
    )
    testthat::test_that(
      desc = paste(text, "keeps every row without a Makefile"),
      code = {
        testthat::expect_identical(
          object = .AITargets(
            text = agents,
            path = project(),
            type = "container",
            root = tempfile(pattern = "none")
          ),
          expected = agents
        )
        testthat::expect_identical(
          object = .AITargetsRules(file = tempfile(pattern = "none")),
          expected = list()
        )
      }
    )
    testthat::test_that(
      desc = paste(text, "reads the project's own Makefile"),
      code = {
        root <- project(
          makefile = c(
            ".PHONY: all test sim-run_2 lint",
            "test := value",
            "word ?= value",
            "linked = a:b",
            "spec ::= value",
            "# send: a comment",
            "all: project sim-run_2 # the rest",
            "\t@echo lint: no",
            "project:",
            "sim-run_2 tree2 : project | order ; @echo x",
            "\t@echo done"
          )
        )
        rules <- .AITargetsRules(file = file.path(root, "Makefile"))
        testthat::expect_identical(
          object = rules,
          expected = list(
            all = c("project", "sim-run_2"),
            project = character(length = 0L),
            "sim-run_2" = "project",
            tree2 = "project"
          )
        )
        out <- .AITargets(
          text = c(
            "## Make targets",
            "",
            "| Target | Does |",
            "|---|---|",
            "| `make all` | build, docs |",
            "| `make test [PARTS=4]` | the tests |",
            "| `make sim-run_2 N=<n>` | the simulation |",
            "| `make tree2` | the folders |",
            "| `make spec TOPIC=<topic>` | a spec |",
            "",
            "## Size",
            "",
            "| `make test` | not a row of the table |"
          ),
          path = root,
          type = "package"
        )
        testthat::expect_identical(
          object = out,
          expected = c(
            "## Make targets",
            "",
            "| Target | Does |",
            "|---|---|",
            "| `make all` | project, sim-run_2 |",
            "| `make sim-run_2 N=<n>` | the simulation |",
            "| `make tree2` | the folders |",
            "",
            "## Size",
            "",
            "| `make test` | not a row of the table |"
          )
        )
      }
    )
  },
  text = "test-rProject-ai-targets-dot"
)
