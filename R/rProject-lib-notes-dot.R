.LibNotes <- function(root,
                      repo,
                      key) {
  # the full texts of an entry in .setup/notes/<ext>/ of the local project
  # and of its private clone (.verify), parts and supplements included
  stem <- paste0(repo, "-", key)
  folders <- c(
    file.path(root, repo, ".setup", "notes"),
    file.path(root, repo, ".verify", ".setup", "notes")
  )
  files <- list.files(
    path = folders[dir.exists(paths = folders)],
    recursive = TRUE,
    full.names = TRUE
  )
  name <- basename(path = files)
  part <- paste0(stem, "-ch")
  own <- startsWith(x = name, prefix = paste0(stem, ".")) |
    startsWith(x = name, prefix = part)
  full <- grepl(pattern = "\\.(pdf|epub|djvu)$", x = name, ignore.case = TRUE)
  files[own & full]
}
