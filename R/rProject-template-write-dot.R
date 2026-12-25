.TemplateWrite <- function(path,
                           type,
                           check) {
  settings <- .TemplateSettings(path = path)
  if (identical(x = type, y = "rProject")) {
    if (!check) {
      .TemplateSources(path = path)
    }
    root <- file.path(path, "inst", "template")
  } else {
    root <- system.file(
      "template",
      package = "rProject",
      mustWork = TRUE
    )
  }
  files <- .TemplateFiles(
    type = type,
    root = root,
    settings = settings
  )
  # placeholder values: the project, its public repository, and the
  # daily docker workflow's settings (project.R)
  info <- .RepoInfo(path = path)
  public <- info$public_github
  values <- .TemplateKeys(settings = settings, public = public)
  # a file that names the public repository is not written without one
  needs_public <- rep(x = FALSE, times = nrow(x = files))
  needs_public[files$fill] <- .TemplateHas(
    files = files$source[files$fill],
    keys = c("public", "owner", "repo")
  )
  if (!nzchar(x = values$public) && any(needs_public)) {
    message(
      paste0(
        "\n\nNo public repository (.setup/repo/public-github.md);",
        " not written:\n",
        paste(files$path[needs_public], collapse = "\n"),
        "\n\n"
      )
    )
    files <- files[!needs_public, ]
  }
  if (any(files$daily)) {
    following <- settings$workflow_next
    following <- following[nzchar(x = following)]
    problems <- character(length = 0)
    if (!nzchar(x = values$title)) {
      problems <- "workflow_title is missing"
    }
    valid <- grepl(pattern = "^[^/ ]+/[^/ ]+$", x = following)
    if (any(!valid)) {
      problems <- c(
        problems,
        paste0(
          "workflow_next \"",
          following[!valid],
          "\" is not owner/repository"
        )
      )
    }
    if (length(x = problems) > 0L) {
      stop(
        paste0(
          "\n\n",
          paste(files$path[files$daily], collapse = ", "),
          ": ",
          paste(problems, collapse = "; "),
          " in .setup/scripts/project.R.\n\n"
        ),
        call. = FALSE
      )
    }
  }
  content <- function(i) {
    if (files$kind[i] == "dir") {
      character(length = 0)
    } else {
      .TemplateFill(
        text = readLines(con = files$source[i], warn = FALSE),
        values = values
      )
    }
  }
  target <- file.path(path, files$path)
  exists <- file.exists(target)
  differs <- !exists
  # an existing folder's .gitignore is the user's: never compared
  plain <- exists & files$kind == "file" & !files$fill
  differs[plain] <- tools::md5sum(files = target[plain]) !=
    tools::md5sum(files = files$source[plain])
  for (i in which(x = exists & files$fill)) {
    differs[i] <- !identical(
      x = readLines(con = target[i], warn = FALSE),
      y = content(i)
    )
  }
  # every template file is written (the template wins); the ones kept in
  # Overleaf as regular files are named for upload
  write <- differs
  kept <- write & .TemplateKept(path = path, files = files)
  edited <- write & exists & !kept
  removed <- .TemplateRemove(
    path = path,
    root = root,
    check = check
  )
  if (!check) {
    for (i in which(x = write)) {
      dir.create(
        path = dirname(path = target[i]),
        showWarnings = FALSE,
        recursive = TRUE
      )
      if (files$kind[i] == "file" && !files$fill[i]) {
        .TemplateAtomic(target = target[i], from = files$source[i])
      } else {
        .TemplateAtomic(target = target[i], text = content(i))
      }
    }
  }
  if (any(write)) {
    message(
      paste0(
        "\n\n",
        ifelse(
          test = check,
          yes = "Template files to write:\n",
          no = "Template files written:\n"
        ),
        paste(files$path[write], collapse = "\n"),
        "\n\n"
      )
    )
  }
  if (any(edited)) {
    message(
      paste0(
        "\n\n",
        ifelse(test = check, yes = "To overwrite", no = "Overwritten"),
        " (the template wins; change it in rProject's inst/template/):\n",
        paste(files$path[edited], collapse = "\n"),
        "\n\n"
      )
    )
  }
  if (any(kept)) {
    message(
      paste0(
        "\n\nTo upload to Overleaf (kept there as regular files; if one",
        " is still a link, delete the link first):\n",
        paste(files$path[kept], collapse = "\n"),
        "\n\n"
      )
    )
  }
  if (!any(write) && length(x = removed) == 0L) {
    message("\n\nTemplate files are up to date.\n\n")
  }
  if (identical(x = type, y = "review")) {
    # a review is local only: no .sim/, and its .gitignore is the manifest's
    once <- .TemplateOnceSets(
      path = path,
      sets = "review",
      root = root,
      check = check
    )
  } else {
    once <- c(
      .TemplateOnce(path = path, root = root, check = check, type = type),
      .OrganizeOnce(
        path = path,
        type = type,
        scope = settings$scope,
        root = root,
        check = check
      ),
      .GrantOnce(
        path = path,
        type = type,
        sponsor = settings$sponsor,
        root = root,
        check = check
      ),
      .InfraOnce(
        path = path,
        type = type,
        root = root,
        check = check
      )
    )
  }
  # union: a missing root .gitignore may be a manifest row too
  written <- union(x = files$path[write], y = once)
  attr(x = written, which = "removed") <- removed
  written
}
