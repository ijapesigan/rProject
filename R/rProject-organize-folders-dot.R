.OrganizeFolders <- function(path) {
  # the project's own folders, in .setup/organize/folders.tsv
  # (folder, purpose): known to Tree() and listed in AGENTS.md;
  # a row may name a top-level file (the scope's table), which
  # Conform() then takes as standard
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
      # a folder ends with /, as in inst/template/folders.tsv;
      # a name that is a file in the project stays as it is
      is_file <- file.exists(file.path(path, folders$folder)) &
        !dir.exists(paths = file.path(path, folders$folder))
      folders$folder[!is_file] <- sub(
        pattern = "/*$",
        replacement = "/",
        x = folders$folder[!is_file]
      )
    }
  }
  rownames(x = folders) <- NULL
  folders
}
