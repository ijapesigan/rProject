.VerifyByproducts <- function(path,
                              files) {
  # the build files of a LaTeX document outside detritus/ (a project's own
  # folder, such as doc/ of an infra project): a file with the extension of
  # a LaTeX by-product, next to the source of the same name (.tex, .Rtex,
  # .ltx), that the project's root .gitignore ignores. Only for files that
  # are not in the private repository (the caller passes those): such a file
  # is not a new file to send. "Ignored" alone is not the rule: the
  # .gitignore shapes the public export, and the private folders
  # (.setup/ai/, .setup/logs/, ...) and results held back from the public
  # repository are ignored and sent
  extension <- paste0(
    "\\.(aux|bbl|bcf|blg|fdb_latexmk|fls|lof|log|lot|nav|out|",
    "run\\.xml|snm|synctex\\.gz|toc|vrb|xdv)$"
  )
  files <- files[grepl(pattern = extension, x = files)]
  stems <- file.path(
    path,
    sub(pattern = extension, replacement = "", x = files)
  )
  source <- file.exists(paste0(stems, ".tex")) |
    file.exists(paste0(stems, ".Rtex")) |
    file.exists(paste0(stems, ".ltx"))
  .VerifyIgnored(path = path, files = files[source])
}
