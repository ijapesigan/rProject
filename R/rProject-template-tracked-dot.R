.TemplateTracked <- function(path,
                             private) {
  # the files make writes that the private repository still has, in a project
  # that keeps none of them (.TemplateDropped()): the next log lists them
  # under "Delete", and the send deletes them there, never here. Only files
  # that are here too: make has written them. bib.bib is not one of them: in
  # a clone Bib() copies it (the vignettes need it), and nothing writes it
  out <- character(length = 0L)
  if (.TemplateDropped(path = path)) {
    files <- .TemplateFiles(
      type = .TemplateType(path = path),
      settings = .TemplateSettings(path = path)
    )
    made <- c(
      files$path[
        files$kind == "file" & !.TemplateKept(path = path, files = files)
      ],
      "latexmkrc",
      "project.Rproj",
      "R/RcppExports.R"
    )
    made <- unique(x = made[basename(path = made) != ".gitignore"])
    out <- sort(
      x = made[
        file.exists(file.path(private, made)) &
          file.exists(file.path(path, made))
      ]
    )
  }
  out
}
