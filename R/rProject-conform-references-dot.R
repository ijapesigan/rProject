.ConformReferences <- function(path) {
  # a <pkg>-zzz-references.Rtex (the whole bib.bib) belongs only in rProject
  # (lib-apa.Rtex, lib-reading.Rtex); each document prints its own
  # bibliography, so a copy elsewhere is deleted in Overleaf
  files <- character(length = 0)
  if (!identical(x = .VerifyProject(path = path), y = "rProject")) {
    files <- list.files(
      path = file.path(path, ".setup", "latex"),
      pattern = "-zzz-references\\.Rtex$"
    )
  }
  if (length(x = files) > 0L) {
    .ConformRow(
      rule = "references-rtex",
      class = "fix",
      file = file.path(".setup", "latex", files),
      message = paste(
        "the references PDF is rProject's (lib-apa.Rtex, lib-reading.Rtex):",
        "delete in Overleaf, with its PDF in .setup/latex/pdf/"
      ),
      fix = "remove-overleaf"
    )
  } else {
    .ConformEmpty()
  }
}
