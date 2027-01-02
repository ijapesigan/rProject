.AIType <- function(path,
                    project) {
  # the type line in project.R (Template()), when present
  template <- .TemplateType(path = path)
  if (!is.null(x = template)) {
    type <- list(
      rProject = "package",
      cran = c("package", "cran"),
      man = "manuscript",
      lib = "library",
      talk = "talk",
      cv = "cv",
      organize = "organize",
      grant = "grant",
      infra = "infra",
      website = "website",
      docker = "container",
      review = "review"
    )[[template]]
    if (file.exists(file.path(path, ".sim", "README.md"))) {
      type <- c(type, "simulation")
    }
  } else {
    manuscripts <- list.files(
      path = file.path(path, ".setup", "latex"),
      pattern = "-manuscript.*\\.Rtex$"
    )
    # every project has the template's .sim/make.sh (a SLURM job for
    # make all); a simulation has .sim/README.md, which describes it (the
    # template must not ship one)
    # cran-* folders: project.R names the package, not the folder
    folder <- basename(path = normalizePath(path = path, mustWork = FALSE))
    type <- c(
      manuscript = length(x = manuscripts) > 0L ||
        grepl(pattern = "^man", x = project),
      simulation = file.exists(file.path(path, ".sim", "README.md")),
      package = grepl(pattern = "^cran-", x = folder),
      cran = grepl(pattern = "^cran-", x = folder),
      library = grepl(pattern = "^lib-", x = project),
      talk = grepl(pattern = "^talks", x = project),
      container = grepl(pattern = "^docker-", x = project),
      organize = grepl(pattern = "^organize-", x = project),
      grant = grepl(pattern = "^grant-", x = project),
      infra = grepl(pattern = "^home-", x = project),
      website = grepl(
        pattern = "^website$|[.]github[.]io$",
        x = project
      ),
      review = grepl(pattern = "^Review-", x = project)
    )
    type <- names(x = type)[type]
    if (length(x = type) == 0L) {
      type <- "package"
    }
  }
  type
}
