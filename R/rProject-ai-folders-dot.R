.AIFolders <- function(path,
                       type) {
  # the folder map of AGENTS.md: the standard folders of the project's
  # template type (inst/template/folders.tsv)
  folders <- .TemplateFolders(
    type = .TemplateTypeGuess(path = path, type = type)
  )
  # an organize project's own folders (.setup/organize/folders.tsv)
  local <- .OrganizeFolders(path = path)
  local <- local[!(local$folder %in% folders$folder), ]
  paste0(
    "| `",
    c(folders$folder, local$folder),
    "` | ",
    c(folders$purpose, local$purpose),
    c(
      ifelse(test = folders$private, yes = " (private)", no = ""),
      rep(x = " (this project)", times = nrow(x = local))
    ),
    " |",
    collapse = "\n"
  )
}
