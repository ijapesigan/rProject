.ConformGitignore <- function(path,
                              template) {
  # the root .gitignore shapes the public export: a missing one is written
  # (fix); a private folder of folders.tsv that it does not exclude is for
  # the user to decide, since the file may be the project's own
  source <- file.path(path, ".gitignore")
  if (!file.exists(source)) {
    out <- .ConformRow(
      rule = "gitignore-missing",
      class = "fix",
      file = ".gitignore",
      message = "no root .gitignore: make auto would export private files",
      fix = "default"
    )
  } else {
    folders <- .TemplateFolders(type = template$type, root = template$root)
    # .setup/latex/clean/ has its own .gitignore (LatexClean() writes it)
    folders <- setdiff(
      x = folders$folder[folders$private],
      y = ".setup/latex/clean/"
    )
    # the file alone, in an empty repository: the same rules as git
    root <- tempfile(pattern = "gitignore")
    dir.create(path = root)
    on.exit(expr = unlink(x = root, recursive = TRUE), add = TRUE)
    file.copy(from = source, to = root)
    system2(
      command = "git",
      args = c("init", "-q", .ShellQuote(x = root)),
      stdout = FALSE,
      stderr = FALSE
    )
    probes <- paste0(folders, "file")
    ignored <- suppressWarnings(
      expr = system2(
        command = "git",
        args = c(
          "-C",
          .ShellQuote(x = root),
          "check-ignore",
          "--no-index",
          "--stdin"
        ),
        input = probes,
        stdout = TRUE,
        stderr = FALSE
      )
    )
    open <- folders[!(probes %in% ignored)]
    out <- .ConformRow(
      rule = "gitignore-private",
      class = "decide",
      file = rep(x = ".gitignore", times = length(x = open)),
      message = sprintf(
        fmt = "does not exclude the private folder %s",
        open
      )
    )
  }
  out
}
