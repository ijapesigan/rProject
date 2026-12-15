.LibInboxApply <- function(row,
                           path,
                           root,
                           write) {
  # file one approved row; the table is edited by hand, so its values are
  # checked before they become paths
  repo_ok <- grepl(
    pattern = "^lib-[0-9]{4}-[0-9]{4}-[a-z]+$",
    x = row$repository
  )
  inside <- row$file == basename(path = row$file) &&
    file.exists(file.path(path, row$file))
  if (!inside) {
    stop("the file is not in the inbox", call. = FALSE)
  }
  if (!grepl(pattern = "^[A-Za-z0-9-]*$", x = row$key)) {
    stop("the key has characters a key cannot have", call. = FALSE)
  }
  source_file <- file.path(path, row$file)
  ext <- tolower(x = tools::file_ext(x = row$file))
  key <- row$key
  repo <- row$repository
  questions <- ""
  if (row$action == "new") {
    if (!grepl(pattern = "^doi:", x = row$identifier)) {
      stop("no DOI: add the entry by hand", call. = FALSE)
    }
    added <- LibAdd(
      doi = sub(pattern = "^doi:", replacement = "", x = row$identifier),
      root = root,
      key = if (nzchar(x = key)) {
        key
      },
      write = write
    )
    # the repository and key that LibAdd() used
    repo <- basename(
      path = dirname(path = dirname(path = dirname(path = dirname(
        path = added$file
      ))))
    )
    key <- sub(
      pattern = paste0("^", repo, "-(.*)\\.bib$"),
      replacement = "\\1",
      x = basename(path = added$file)
    )
    questions <- added$questions
    row$repository <- repo
  } else {
    entry <- file.path(
      root,
      repo,
      ".setup",
      "latex",
      "bib",
      paste0(repo, "-", key, ".bib")
    )
    if (!repo_ok || !file.exists(entry)) {
      stop("the entry is not in the library", call. = FALSE)
    }
  }
  full_text <- ext %in% c("pdf", "epub", "djvu")
  status <- if (!write) {
    "would be filed"
  } else if (!full_text) {
    "entry added, no full text copied"
  } else {
    folder <- file.path(root, repo, ".setup", "notes", ext)
    dir.create(path = folder, showWarnings = FALSE, recursive = TRUE)
    target <- file.path(folder, paste0(repo, "-", key, ".", ext))
    if (!file.exists(target)) {
      file.copy(from = source_file, to = target, overwrite = FALSE)
    }
    if (identical(
      x = unname(obj = tools::md5sum(files = source_file)),
      y = unname(obj = tools::md5sum(files = target))
    )) {
      "filed"
    } else {
      "not copied: a different file is there"
    }
  }
  .LibInboxResult(row = row, status = status, key = key, questions = questions)
}
