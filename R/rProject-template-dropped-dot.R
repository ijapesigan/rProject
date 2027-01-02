.TemplateDropped <- function(path) {
  # TRUE when the private repository keeps no file that make writes, but the
  # Makefile and the .gitignore files: nothing compiles there. That needs
  # "none" in .setup/repo/private-overleaf.md and no share repository (its
  # co-authors compile in Overleaf). Never in rProject: its own copies are
  # the sources of the template (.TemplateSources())
  type <- .TemplateType(path = path)
  .RepoOverleafNone(info = .RepoInfo(path = path)) &&
    !file.exists(file.path(path, ".setup", "repo", "share-github.md")) &&
    !is.null(x = type) &&
    !identical(x = type, y = "rProject")
}
