#' Write the Project's AI Instructions
#'
#' Writes the instruction files that AI tools read in this project,
#' on top of the global instructions installed by [AIGlobal()].
#'
#' - `.setup/ai/project.md`: project facts that the user maintains.
#'   Created once and never overwritten.
#' - `.setup/todo/`: the user's to-do list, `todo.txt`, which agents read
#'   when planning and never edit, with a `.gitignore` that keeps the
#'   folder out of the public repository.
#'   Created only if the folder does not exist.
#' - `AGENTS.md` (Codex, Copilot CLI, Claude through `CLAUDE.md`),
#'   `CLAUDE.md` (Claude Code), and `.github/copilot-instructions.md`
#'   (Copilot in the IDE): generated, and rewritten when they change.
#'
#' All of them are private (gitignored and excluded from the package build).
#'
#' The project type comes from `type`,
#' else from an `ai` list in `.setup/scripts/project.R`
#' (e.g., `ai <- list(type = c("manuscript", "simulation"))`),
#' else from the template type in `.setup/scripts/project.R`
#' (`type <- "cran"`; see [Template()]),
#' else it is detected:
#' `"simulation"` if `.sim/README.md` (which describes the simulation)
#' exists,
#' `"manuscript"` if a `*-manuscript*.Rtex` exists
#' or the name starts with `man`,
#' `"package"` and `"cran"` for a `cran-*` folder
#' (its `project.R` names the package),
#' `"library"` for `lib-*`, `"talk"` for `talks*`,
#' `"container"` for `docker-*`,
#' `"website"` for `website` and `*.github.io`,
#' otherwise `"package"`.
#'
#' Where the project lives (the private GitHub repository, the Overleaf
#' project, and the public GitHub repository) comes from `.setup/repo/`,
#' which [Project()] creates when it is missing.
#'
#' The "Make targets" table of `AGENTS.md` lists only the targets of the
#' project's `Makefile` (when there is none, of its type's template
#' `Makefile`), and its `make all` row says what `all` runs for the type.
#'
#' The user chooses the Apptainer image and runs `apptainer exec`;
#' the instructions tell agents not to pick an image.
#'
#' @author Ivan Jacob Agaloos Pesigan
#'
#' @inheritParams LibPaths
#' @param type Character vector.
#'   Project types: any of `"package"`, `"cran"` (a package on CRAN or
#'   headed there; with `"package"`), `"manuscript"`, `"simulation"`,
#'   `"library"`, `"talk"`, `"cv"`, `"organize"`, `"grant"`,
#'   `"infra"`, `"website"`, `"container"`, and `"review"`.
#' @return Returns the paths of the files that were written, invisibly.
#' @examples
#' \dontrun{
#' AI(path = getwd())
#' }
#' @export
AI <- function(path,
               type = NULL) {
  project <- .VerifyProject(path = path)
  settings <- .AISettings(path = path)
  if (is.null(x = type)) {
    type <- settings$type
  }
  if (is.null(x = type)) {
    type <- .AIType(path = path, project = project)
  }
  info <- .RepoInfo(path = path)
  shown <- function(x, missing) {
    ifelse(test = is.na(x = x), yes = missing, no = paste0("`", x, "`"))
  }
  values <- c(
    project = project,
    types = paste(type, collapse = ", "),
    private_github = shown(
      x = info$private_github,
      missing = paste0(
        "`jeksterslab-psu/",
        project,
        "` (assumed; see `.setup/repo/`)"
      )
    ),
    private_overleaf = shown(
      x = info$private_overleaf,
      missing = "not recorded (`.setup/repo/private-overleaf.md`)"
    ),
    public_github = ifelse(
      test = attr(x = info, which = "public_none"),
      yes = "none",
      no = shown(
        x = info$public_github,
        missing = "not recorded (`.setup/repo/public-github.md`)"
      )
    ),
    folders = .AIFolders(
      path = path,
      type = type
    ),
    targets = .AIRows(
      type = type,
      rows = list(
        website = c(
          paste(
            "| `make data` | refresh `data/` from the other projects",
            "(`scripts/data.R`; local only) |"
          ),
          paste(
            "| `make website` | render the pages into `_site/`;",
            "a warning stops it |"
          ),
          paste(
            "| `make websitecheck` | check `_site/`: links, counts, contrast,",
            "and privacy (`scripts/check.R`) |"
          )
        ),
        manuscript = c(
          "| `make latex` | knit and compile the manuscript |",
          "| `make pdf` | a clean LaTeX build |",
          paste(
            "| `make latexclean` | clean copies (changes accepted) with their",
            "assets, PDF, and tracked PDF in `.setup/latex/clean/` (private) |"
          ),
          paste(
            "| `make submitted ROUND=<name>` | the files of a submitted round",
            "(PDFs, zips, README) in `.setup/submitted/` (private; sent) |"
          )
        )
      )
    ),
    sections = paste(
      setdiff(
        x = c(
          vapply(
            X = intersect(
              x = c(
                "manuscript",
                "simulation",
                "package",
                "cran",
                "library",
                "talk",
                "cv",
                "organize",
                "grant",
                "infra",
                "website",
                "container",
                "review"
              ),
              y = type
            ),
            FUN = function(x) {
              paste(
                .AITemplate(file = paste0("section-", x, ".md")),
                collapse = "\n"
              )
            },
            FUN.VALUE = character(length = 1)
          ),
          .OrganizeSections(path = path, type = type),
          .GrantSections(path = path, type = type)
        ),
        y = ""
      ),
      collapse = "\n"
    )
  )
  header <- paste0(
    "<!-- Generated by rProject::AI(). Do not edit; ",
    "edit .setup/ai/project.md, or the ai list in .setup/scripts/project.R. -->"
  )
  agents <- c(
    header,
    "",
    .AITargets(
      text = .AIFill(text = .AITemplate(file = "agents.md"), values = values),
      path = path,
      type = type
    )
  )
  written <- c(
    .AIWrite(
      file = file.path(path, "AGENTS.md"),
      text = agents
    ),
    .AIWrite(
      file = file.path(path, "CLAUDE.md"),
      text = c(header, "", "@AGENTS.md", "@.setup/ai/project.md")
    ),
    .AIWrite(
      file = file.path(path, ".github", "copilot-instructions.md"),
      text = c(
        header,
        "",
        .AIFill(
          text = .AITemplate(file = "copilot-instructions.md"),
          values = values
        )
      )
    )
  )
  project_md <- file.path(path, ".setup", "ai", "project.md")
  if (!file.exists(project_md)) {
    written <- c(
      written,
      .AIWrite(
        file = project_md,
        text = .AIFill(text = .AITemplate(file = "project.md"), values = values)
      )
    )
  }
  # the user's to-do list: created only if the folder does not exist
  todo <- file.path(path, ".setup", "todo")
  if (!dir.exists(paths = todo)) {
    written <- c(
      written,
      .AIWrite(file = file.path(todo, "todo.txt"), text = "TODO"),
      .AIWrite(file = file.path(todo, ".gitignore"), text = "*")
    )
  }
  message(
    paste0(
      "\n\nAI instructions for ",
      project,
      " (",
      values[["types"]],
      "): ",
      ifelse(
        test = length(x = written) > 0L,
        yes = paste0(
          "wrote ",
          paste(basename(path = written), collapse = ", ")
        ),
        no = "up to date"
      ),
      ".\n\n"
    )
  )
  invisible(x = written)
}
