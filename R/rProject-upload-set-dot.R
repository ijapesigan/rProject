.UploadSet <- function(path,
                       files,
                       template = .ConformTemplate(path = path)) {
  # TRUE for the files an upload folder may hold: everything except the
  # template files that make writes (.TemplateKept() is the one rule, also
  # for .VerifyChanges() and Template())
  made <- template$files$path[
    !.TemplateKept(path = path, files = template$files)
  ]
  !(files %in% made)
}
