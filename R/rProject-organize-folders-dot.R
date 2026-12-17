.OrganizeFolders <- function(path) {
  # the project's own folders, in .setup/organize/folders.tsv
  # (folder, purpose): known to Tree() and listed in AGENTS.md
  file <- file.path(path, ".setup", "organize", "folders.tsv")
  folders <- data.frame(
    folder = character(length = 0L),
    purpose = character(length = 0L)
  )
  if (file.exists(file)) {
    table <- utils::read.delim(
      file = file,
      colClasses = "character",
      quote = ""
    )
    if (all(c("folder", "purpose") %in% names(x = table))) {
      folders <- table[nzchar(x = table$folder), c("folder", "purpose")]
      # a folder ends with /, as in inst/template/folders.tsv
      folders$folder <- sub(
        pattern = "/*$",
        replacement = "/",
        x = folders$folder
      )
    }
  }
  rownames(x = folders) <- NULL
  folders
}
