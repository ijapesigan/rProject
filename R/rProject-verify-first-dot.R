.VerifyFirst <- function(path,
                         private,
                         files) {
  # the files to skip among those that only a first push needs (latexmkrc,
  # project.Rproj, data/*.rda): make rewrites them, so they are not compared
  # once the private repository has them; a data set counts only when R/
  # documents it (the package does not install without its file). Without
  # Overleaf (.TemplateDropped()), latexmkrc and project.Rproj never count
  data <- grepl(pattern = "^data/.*\\.rda$", x = files)
  root <- files %in% c("latexmkrc", "project.Rproj")
  first <- data | root
  lines <- unlist(
    x = lapply(
      X = list.files(
        path = file.path(path, "R"),
        pattern = "\\.R$",
        full.names = TRUE
      ),
      FUN = readLines,
      warn = FALSE
    )
  )
  documented <- sub(
    pattern = "^[\"']([^\"']+)[\"']\\s*$",
    replacement = "\\1",
    x = grep(pattern = "^[\"'][^\"']+[\"']\\s*$", x = lines, value = TRUE)
  )
  name <- sub(pattern = "\\.rda$", replacement = "", x = basename(path = files))
  files[
    first & (
      file.exists(file.path(private, files)) |
        (data & !(name %in% documented)) |
        (root & .TemplateDropped(path = path))
    )
  ]
}
