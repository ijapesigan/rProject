## ---- test-rProject-template-files
lapply(
  X = 1,
  FUN = function(i,
                 text) {
    root <- system.file("template", package = "rProject", mustWork = TRUE)
    encode <- function(path) {
      vapply(
        X = strsplit(x = path, split = "/", fixed = TRUE),
        FUN = function(x) {
          paste(
            sub(pattern = "^\\.", replacement = "dot-", x = x),
            collapse = "/"
          )
        },
        FUN.VALUE = character(length = 1)
      )
    }
    manifest <- utils::read.delim(
      file = file.path(root, "manifest.tsv"),
      colClasses = "character"
    )
    testthat::test_that(
      desc = paste(
        text,
        "every manifest row has its file and every file its row"
      ),
      code = {
        sources <- file.path(manifest$set, encode(manifest$path))
        testthat::expect_true(
          object = all(file.exists(file.path(root, sources)))
        )
        sets <- unique(x = unlist(x = .TemplateSets()))
        on_disk <- unlist(
          x = lapply(
            X = sets,
            FUN = function(set) {
              file.path(
                set,
                list.files(
                  path = file.path(root, set),
                  all.files = TRUE,
                  recursive = TRUE,
                  no.. = TRUE
                )
              )
            }
          )
        )
        testthat::expect_setequal(object = on_disk, expected = sources)
        testthat::expect_true(object = all(manifest$set %in% sets))
      }
    )
    testthat::test_that(
      desc = paste(text, "shared files are the same in every set"),
      code = {
        same <- function(files) {
          length(
            x = unique(x = tools::md5sum(files = file.path(root, files)))
          ) == 1
        }
        testthat::expect_true(
          object = same(c("package/Makefile", "talk/Makefile"))
        )
        testthat::expect_true(
          object = same(
            paste0(
              c("common", "review"),
              "/dot-setup/scripts/make-project.R"
            )
          )
        )
        testthat::expect_true(
          object = same(
            paste0(
              c(
                "package",
                "talk",
                "cv",
                "organize",
                "grant",
                "infra",
                "website",
                "lib",
                "docker"
              ),
              "/dot-setup/scripts/verify.sh"
            )
          )
        )
        for (f in c("make-config.R", "verify.sh")) {
          testthat::expect_true(
            object = same(
              paste0(
                c(
                  "package",
                  "talk",
                  "cv",
                  "organize",
                  "grant",
                  "infra",
                  "website"
                ),
                "/dot-setup/scripts/",
                f
              )
            )
          )
        }
      }
    )
    testthat::test_that(
      desc = paste(text, "no path is in two sets of one type"),
      code = {
        for (type in names(x = .TemplateSets())) {
          path <- .TemplateFiles(type = type)$path
          testthat::expect_equal(
            object = path[duplicated(x = path)],
            expected = character(length = 0)
          )
        }
      }
    )
    testthat::test_that(
      desc = paste(text, "docker has the shared layer, less what it skips"),
      code = {
        testthat::expect_equal(
          object = .TemplateSets()$docker,
          expected = c("common", "docker")
        )
        testthat::expect_equal(
          object = .TemplateSkip()$docker,
          expected = c(
            .TemplateSkip()$infra,
            ".setup/scripts/image-lock.sh"
          )
        )
        files <- .TemplateFiles(type = "docker")
        # the shared scripts come from common: docker keeps no copy
        shared <- file.path(
          ".setup",
          "scripts",
          c(
            ".gitignore",
            "agents.sh",
            "clone.sh",
            "clone-overleaf.sh",
            "clone-private.sh",
            "make-install.R",
            "make-packages.R",
            "make-project.R",
            "send.sh",
            "share.sh"
          )
        )
        shared <- c(".github/.gitignore", shared)
        testthat::expect_equal(
          object = setdiff(x = shared, y = files$path),
          expected = character(length = 0)
        )
        testthat::expect_true(
          object = all(files$set[files$path %in% shared] == "common")
        )
        # the image's own files
        own <- c(
          "Makefile",
          ".gitignore",
          ".setup/readme/README.Rmd",
          ".setup/scripts/verify.sh",
          ".github/workflows/make.yml",
          "scripts/rproject.sh"
        )
        testthat::expect_equal(
          object = unique(x = files$set[match(x = own, table = files$path)]),
          expected = "docker"
        )
        # no preamble, knitr scripts, load.R, or texHelper, and no
        # image-lock.sh: an image has no lock (.TemplateSkip())
        testthat::expect_false(
          object = any(
            grepl(
              pattern = "^\\.setup/(latex|load|r-miscellaneous)/",
              x = files$path
            )
          )
        )
        testthat::expect_false(
          object = ".setup/scripts/image-lock.sh" %in% files$path
        )
        testthat::expect_true(
          object = ".setup/scripts/image-lock.sh" %in%
            .TemplateFiles(type = "infra")$path
        )
        testthat::expect_true(
          object = all(file.exists(files$source[files$kind == "file"]))
        )
      }
    )
    testthat::test_that(
      desc = paste(text, "the docker Makefile has what an image runs"),
      code = {
        lines <- readLines(
          con = file.path(root, "docker", "Makefile"),
          warn = FALSE
        )
        targets <- unlist(
          x = strsplit(
            x = sub(
              pattern = ":.*$",
              replacement = "",
              x = grep(pattern = "^[a-z][a-z ]*:", x = lines, value = TRUE)
            ),
            split = " ",
            fixed = TRUE
          )
        )
        # the Make Project workflow (clean, push), .sim/make.sh (project,
        # upgrade, all, release), send.sh, share.sh, and make agents
        testthat::expect_equal(
          object = setdiff(
            x = c(
              "clean", "push", "project", "upgrade", "all", "release",
              "auto", "clone", "send", "verify", "share", "sharepull",
              "agents", "conform", "lint", "log", "readme"
            ),
            y = targets
          ),
          expected = character(length = 0)
        )
        testthat::expect_equal(
          object = intersect(
            x = c(
              "pkgdown", "quarto", "latex", "pdf", "latexclean", "coverage",
              "vignettes", "tikz", "tinytex", "bib"
            ),
            y = targets
          ),
          expected = character(length = 0)
        )
        # every prerequisite is a target of the file
        needs <- unlist(
          x = strsplit(
            x = trimws(
              x = sub(
                pattern = "^[^:]*:",
                replacement = "",
                x = grep(pattern = "^[a-z][a-z ]*:", x = lines, value = TRUE)
              )
            ),
            split = " +"
          )
        )
        testthat::expect_equal(
          object = setdiff(x = needs, y = targets),
          expected = character(length = 0)
        )
        # make-project.R is the shared one: docker keeps no copy
        testthat::expect_false(
          object = any(
            grepl(
              pattern = "template/docker/dot-setup",
              x = lines,
              fixed = TRUE
            )
          )
        )
      }
    )
    testthat::test_that(
      desc = paste(text, "every type but review can send"),
      code = {
        for (type in names(x = .TemplateSets())) {
          path <- .TemplateFiles(type = type)$path
          for (f in c("send.sh", "verify.sh")) {
            testthat::expect_equal(
              object = file.path(".setup", "scripts", f) %in% path,
              expected = type != "review"
            )
          }
        }
      }
    )
    testthat::test_that(
      desc = paste(text, "verify.sh puts .verify on the default branch"),
      code = {
        testthat::skip_on_cran()
        testthat::skip_on_os(os = "windows")
        testthat::skip_if(condition = Sys.which(names = "git") == "")
        project <- .TestProject(pattern = "verify with space ")
        origin <- file.path(dirname(path = project), "origin")
        clone <- file.path(project, ".verify")
        git <- function(dir, ...) {
          suppressWarnings(
            expr = system2(
              command = "git",
              args = c(
                "-C",
                shQuote(string = dir),
                "-c",
                "user.name=test",
                "-c",
                "user.email=test@example.com",
                ...
              ),
              stdout = TRUE,
              stderr = TRUE
            )
          )
        }
        commit <- function(value) {
          writeLines(text = value, con = file.path(origin, "a.txt"))
          git(origin, "add", "a.txt")
          git(origin, "commit", "-q", "-m", value)
        }
        dir.create(path = origin)
        git(origin, "init", "-q")
        # not main: the branch comes from the repository
        git(origin, "symbolic-ref", "HEAD", "refs/heads/trunk")
        commit(value = "one")
        git(
          project,
          "clone",
          "-q",
          shQuote(string = origin),
          shQuote(string = clone)
        )
        # on no branch, with a local change, and behind
        git(clone, "checkout", "-q", "--detach")
        writeLines(text = "local", con = file.path(clone, "a.txt"))
        commit(value = "two")
        script <- file.path(
          root,
          "package",
          "dot-setup",
          "scripts",
          "verify.sh"
        )
        out <- system2(
          command = "bash",
          args = c(
            "-c",
            shQuote(
              string = paste(
                "cd",
                shQuote(string = project),
                "&& bash",
                shQuote(string = script)
              )
            )
          ),
          stdout = TRUE,
          stderr = TRUE
        )
        testthat::expect_null(object = attr(x = out, which = "status"))
        testthat::expect_equal(
          object = git(clone, "symbolic-ref", "--short", "HEAD"),
          expected = "trunk"
        )
        testthat::expect_equal(
          object = readLines(con = file.path(clone, "a.txt")),
          expected = "two"
        )
        # send.sh lists the commits to push with the upstream branch
        testthat::expect_equal(
          object = git(
            clone,
            "rev-parse",
            "--abbrev-ref",
            shQuote(string = "@{upstream}")
          ),
          expected = "origin/trunk"
        )
        unlink(x = dirname(path = project), recursive = TRUE)
      }
    )
    testthat::test_that(
      desc = paste(text, "folders.tsv names valid types"),
      code = {
        folders <- .TemplateFolders()
        types <- unlist(
          x = strsplit(x = folders$types, split = ",", fixed = TRUE)
        )
        testthat::expect_true(
          object = all(types %in% c("all", names(x = .TemplateSets())))
        )
        testthat::expect_true(
          object = all(grepl(pattern = "/$", x = folders$folder))
        )
        testthat::expect_false(object = anyNA(x = folders$private))
        testthat::expect_false(object = anyNA(x = folders$create))
        testthat::expect_type(object = folders$example, type = "character")
        testthat::expect_false(object = anyNA(x = folders$example))
        for (type in names(x = .TemplateSets())) {
          testthat::expect_true(
            object = nrow(x = .TemplateFolders(type = type)) > 0L
          )
        }
      }
    )
    testthat::test_that(
      desc = paste(text, "the examples in folders.tsv exist"),
      code = {
        project <- testthat::test_path("..", "..")
        # R CMD check runs without .setup/
        testthat::skip_if_not(
          condition = dir.exists(paths = file.path(project, ".setup", "latex"))
        )
        folders <- .TemplateFolders()
        # an example with a "/" is a file in rProject, else a project
        files <- folders$example[grepl(pattern = "/", x = folders$example)]
        # make writes the .rda files
        files <- files[!grepl(pattern = "\\.rda$", x = files)]
        testthat::expect_true(object = length(x = files) > 0L)
        testthat::expect_equal(
          object = files[!file.exists(file.path(project, files))],
          expected = character(length = 0)
        )
      }
    )
    testthat::test_that(
      desc = paste(text, "the example chain is not a template file"),
      code = {
        examples <- .TemplateFolders()$example
        examples <- examples[grepl(pattern = "normal|example", x = examples)]
        testthat::expect_true(object = length(x = examples) > 0L)
        for (type in names(x = .TemplateSets())) {
          testthat::expect_false(
            object = any(examples %in% .TemplateFiles(type = type)$path)
          )
        }
      }
    )
    testthat::test_that(
      desc = paste(text, "the folder skeleton of each type"),
      code = {
        files <- .TemplateFiles(type = "cran")
        dirs <- files$path[files$kind == "dir"]
        testthat::expect_true(object = ".setup/cpp/.gitignore" %in% dirs)
        testthat::expect_true(object = ".setup/data-raw/.gitignore" %in% dirs)
        testthat::expect_false(
          object = ".setup/bin/.gitignore" %in% .TemplateFiles(
            type = "man"
          )$path
        )
        docker <- .TemplateFiles(type = "docker")
        testthat::expect_false(object = any(docker$kind == "dir"))
      }
    )
    testthat::test_that(
      desc = paste(text, "chosen workflows and the daily file name"),
      code = {
        files <- .TemplateFiles(
          type = "docker",
          settings = list(
            workflows = c(
              "docker-build-push-multi",
              "docker-build-push-daily-multi"
            ),
            workflow_daily = "docs"
          )
        )
        testthat::expect_true(
          object = all(
            c(
              ".github/workflows/docker-build-push-multi.yml",
              ".github/workflows/docker-build-push-daily-multi-docs.yml"
            ) %in% files$path
          )
        )
        testthat::expect_equal(
          object = files$fill[files$set == "workflows"],
          expected = c(FALSE, TRUE)
        )
        plain <- .TemplateFiles(
          type = "docker",
          settings = list(workflows = "docker-build-push-daily-multi")
        )
        testthat::expect_true(
          object = ".github/workflows/docker-build-push-daily-multi.yml" %in%
            plain$path
        )
      }
    )
    testthat::test_that(
      desc = paste(text, "stops on an unknown workflow"),
      code = {
        testthat::expect_error(
          object = .TemplateFiles(
            type = "docker",
            settings = list(workflows = "no-such-workflow")
          ),
          regexp = "Unknown workflows"
        )
      }
    )
    # in the source tree: no workflow outside inst/template/ and the
    # written .github/workflows/
    project <- file.path("..", "..")
    if (file.exists(file.path(project, ".setup", "scripts", "project.R"))) {
      testthat::test_that(
        desc = paste(text, "workflows live only in inst/template"),
        code = {
          yml <- unlist(
            x = lapply(
              X = c(".github", ".setup", "inst"),
              FUN = function(x) {
                file.path(
                  x,
                  list.files(
                    path = file.path(project, x),
                    pattern = "\\.ya?ml$",
                    all.files = TRUE,
                    recursive = TRUE
                  )
                )
              }
            )
          )
          workflows <- yml[grepl(pattern = "(^|/)workflows/", x = yml)]
          testthat::expect_true(
            object = all(
              grepl(
                pattern = "^(inst/template/|\\.github/workflows/)",
                x = workflows
              )
            )
          )
        }
      )
    }
    testthat::test_that(
      desc = paste(text, "make build and make all install before the lint"),
      code = {
        testthat::skip_on_cran()
        testthat::skip_if(condition = !nzchar(x = Sys.which(names = "make")))
        makefile <- file.path(root, "package", "Makefile")
        for (target in c("build", "all")) {
          lines <- system2(
            command = "make",
            args = c("-n", "-f", shQuote(string = makefile), target),
            stdout = TRUE,
            stderr = TRUE
          )
          install <- grep(pattern = "make-install\\.R .*/\\.library", x = lines)
          lint <- grep(pattern = "rProject::Lint\\(", x = lines)
          testthat::expect_length(object = install, n = 1L)
          testthat::expect_length(object = lint, n = 1L)
          testthat::expect_lt(object = install, expected = lint)
          testthat::expect_false(
            object = any(grepl(pattern = "rProject::Clean\\(", x = lines))
          )
        }
      }
    )
    # logical make flags: TRUE only when set to TRUE (GNU make has LINT = lint)
    testthat::test_that(
      desc = paste(text, "Makefile flags ignore make built-ins"),
      code = {
        testthat::skip_on_cran()
        testthat::skip_if(condition = !nzchar(x = Sys.which(names = "make")))
        for (set in c("package", "lib", "docker", "talk")) {
          makefile <- file.path(root, set, "Makefile")
          lines <- readLines(con = makefile, warn = FALSE)
          testthat::expect_false(
            object = any(
              grepl(
                pattern = paste0(
                  "or \\$\\{",
                  "(LINT|TESTS|REMOTE|RECORD|FIXUP|UPDATE)\\}"
                ),
                x = lines
              )
            )
          )
          run <- function(...) {
            system2(
              command = "make",
              args = c("-n", "-f", shQuote(string = makefile), ...),
              stdout = TRUE,
              stderr = TRUE
            )
          }
          testthat::expect_true(
            object = any(grepl(pattern = "lint = FALSE", x = run("conform")))
          )
          testthat::expect_true(
            object = any(
              grepl(pattern = "lint = TRUE", x = run("conform", "LINT=TRUE"))
            )
          )
        }
      }
    )
    testthat::test_that(
      desc = paste(text, "only a step that pushes takes the PAT secret"),
      code = {
        workflows <- list.files(
          path = root,
          pattern = "\\.yml$",
          recursive = TRUE,
          full.names = TRUE
        )
        bad <- unlist(
          x = lapply(
            X = workflows,
            FUN = function(file) {
              lines <- readLines(con = file, warn = FALSE)
              hits <- grep(
                pattern = "GITHUB_PAT[:=] *\\$\\{\\{ *secrets\\.",
                x = lines
              )
              pushes <- vapply(
                X = hits,
                FUN = function(hit) {
                  any(
                    grepl(
                      pattern = "git push",
                      x = lines[seq.int(from = max(1L, hit - 4L), to = hit)],
                      fixed = TRUE
                    )
                  )
                },
                FUN.VALUE = logical(length = 1L)
              )
              paste0(basename(path = file), ":", hits[!pushes])[
                seq_along(along.with = hits[!pushes])
              ]
            }
          )
        )
        testthat::expect_length(object = bad, n = 0L)
      }
    )
  },
  text = "test-rProject-template-files"
)
