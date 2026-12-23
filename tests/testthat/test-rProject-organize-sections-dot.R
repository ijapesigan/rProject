## ---- test-rProject-organize-sections-dot
lapply(
  X = 1,
  FUN = function(i,
                 text) {
    testthat::test_that(
      desc = paste(text, "adds the scope's section and the local rules"),
      code = {
        root <- .TestProject(name = "organize-man", description = FALSE)
        cat(
          "type <- \"organize\"\nscope <- \"man\"\n",
          file = file.path(root, ".setup", "scripts", "project.R"),
          append = TRUE
        )
        testthat::expect_equal(
          object = .OrganizeSections(path = root, type = "cv"),
          expected = ""
        )
        dir.create(path = file.path(root, ".setup", "organize"))
        writeLines(
          text = c("# Local rules", "", "- Ask before filing."),
          con = file.path(root, ".setup", "organize", "local.md")
        )
        writeLines(
          text = c("folder\tpurpose", "reviews\tdecision letters"),
          con = file.path(root, ".setup", "organize", "folders.tsv")
        )
        sections <- strsplit(
          x = .OrganizeSections(path = root, type = "organize"),
          split = "\n",
          fixed = TRUE
        )[[1]]
        testthat::expect_true(object = "## Scope: man" %in% sections)
        testthat::expect_true(object = "## Local rules" %in% sections)
        testthat::expect_true(
          object = which(x = sections == "## Scope: man") <
            which(x = sections == "## Local rules")
        )
        # AI(): the organize section, the scope, the local rules, the folders
        suppressMessages(expr = AI(path = root))
        agents <- readLines(con = file.path(root, "AGENTS.md"))
        testthat::expect_true(object = "## Organize" %in% agents)
        testthat::expect_true(object = "## Scope: man" %in% agents)
        testthat::expect_true(object = "- Ask before filing." %in% agents)
        testthat::expect_false(object = "## CV" %in% agents)
        testthat::expect_true(
          object = any(grepl(pattern = "^\\| `inbox/`", x = agents))
        )
        testthat::expect_true(
          object = "| `reviews/` | decision letters (this project) |" %in%
            agents
        )
        testthat::expect_equal(
          object = .OrganizeFolders(path = root)$folder,
          expected = "reviews/"
        )
        testthat::expect_equal(
          object = .AIType(path = tempdir(), project = "organize-cran"),
          expected = "organize"
        )
        # Tree(): the project's own folders are known
        dir.create(path = file.path(root, "reviews"))
        out <- suppressMessages(expr = Tree(path = root))
        testthat::expect_equal(
          object = out$status[out$folder == "reviews/"],
          expected = "present"
        )
        testthat::expect_equal(
          object = out$status[out$folder == "inbox/"],
          expected = "missing"
        )
        # a row may name a top-level file: Conform() takes it as standard
        writeLines(text = "x", con = file.path(root, "tracker.tsv"))
        writeLines(text = "x", con = file.path(root, "other.tsv"))
        top <- function() {
          rows <- suppressMessages(expr = Conform(path = root))
          rows$file[rows$rule == "top-level"]
        }
        testthat::expect_true(
          object = all(c("tracker.tsv", "other.tsv") %in% top())
        )
        writeLines(
          text = c(
            "folder\tpurpose",
            "reviews\tdecision letters",
            "tracker.tsv\tthe scope's table"
          ),
          con = file.path(root, ".setup", "organize", "folders.tsv")
        )
        testthat::expect_equal(
          object = .OrganizeFolders(path = root)$folder,
          expected = c("reviews/", "tracker.tsv")
        )
        testthat::expect_false(object = "tracker.tsv" %in% top())
        testthat::expect_true(object = "other.tsv" %in% top())
        out <- suppressMessages(expr = Tree(path = root))
        testthat::expect_false(
          object = any(grepl(pattern = "tracker", x = out$folder))
        )
        suppressMessages(expr = AI(path = root))
        testthat::expect_true(
          object = "| `tracker.tsv` | the scope's table (this project) |" %in%
            readLines(con = file.path(root, "AGENTS.md"))
        )
        unlink(x = dirname(path = root), recursive = TRUE)
      }
    )
  },
  text = "test-rProject-organize-sections-dot"
)
