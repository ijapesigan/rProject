#' Copy the Assets of a LaTeX Text and Rewrite Their Paths
#'
#' Copies what the text uses from the project into `folder` and points the
#' text at the copies: figures (`\includegraphics`) to `figures/`; local
#' classes, packages, and bibliography styles (`\documentclass`,
#' `\usepackage`, `\RequirePackage`, `\bibliographystyle`) next to the
#' `.tex`; the bibliography (`\addbibresource`, `\bibliography`) becomes
#' `bib.bib` (its sources are returned, for `.LatexCleanBib()`).
#'
#' @author Ivan Jacob Agaloos Pesigan
#'
#' @param text Character string.
#'   The LaTeX text (one string).
#' @inheritParams .LatexCleanFind
#' @param folder Character string.
#'   The output folder.
#' @return Returns a list: `text` (the rewritten text), `bib` (the paths of
#'   the bibliography sources), and `missing` (figures not found).
#'
#' @examples
#' \dontrun{
#' .LatexCleanAssets(
#'   text = "\\includegraphics{figures/pdf/plot.pdf}",
#'   path = getwd(),
#'   files = list.files(path = ".setup", recursive = TRUE),
#'   folder = tempdir()
#' )
#' }
#'
#' @keywords internal
#' @noRd
.LatexCleanAssets <- function(text,
                              path,
                              files,
                              folder) {
  missing <- character(length = 0L)
  copied <- character(length = 0L)
  # figures
  calls <- gregexpr(
    pattern = "\\\\includegraphics[ \t]*(\\[[^]]*\\])?[ \t]*\\{[^}]*\\}",
    text = text
  )
  rewritten <- regmatches(x = text, m = calls)[[1]]
  for (k in seq_along(along.with = rewritten)) {
    call <- rewritten[k]
    name <- sub(pattern = "^.*\\{([^}]*)\\}$", replacement = "\\1", x = call)
    found <- .LatexCleanFind(
      name = name,
      path = path,
      files = files,
      ext = c(".pdf", ".png", ".jpg", ".jpeg", ".eps")
    )
    if (is.na(x = found)) {
      missing <- c(missing, name)
    } else {
      destination <- copied[found]
      if (is.na(x = destination)) {
        destination <- file.path("figures", basename(path = found))
        if (destination %in% copied) {
          destination <- file.path(
            "figures",
            paste0(length(x = copied) + 1L, "-", basename(path = found))
          )
        }
        dir.create(
          path = file.path(folder, "figures"),
          showWarnings = FALSE,
          recursive = TRUE
        )
        file.copy(
          from = found,
          to = file.path(folder, destination),
          overwrite = TRUE
        )
        copied[found] <- destination
      }
      rewritten[k] <- sub(
        pattern = "\\{[^}]*\\}$",
        replacement = paste0("{", destination, "}"),
        x = call
      )
    }
  }
  regmatches(x = text, m = calls) <- list(rewritten)
  # local classes, packages, and bibliography styles
  local <- function(command, ext) {
    calls <- regmatches(
      x = text,
      m = gregexpr(
        pattern = paste0("\\\\", command, "(\\[[^]]*\\])?\\{[^}]*\\}"),
        text = text
      )
    )[[1]]
    names <- trimws(
      x = unlist(
        x = strsplit(
          x = sub(
            pattern = "^.*\\{([^}]*)\\}$",
            replacement = "\\1",
            x = calls
          ),
          split = ","
        )
      )
    )
    for (name in unique(x = names)) {
      hits <- files[basename(path = files) == paste0(name, ext)]
      if (length(x = hits) > 0) {
        file.copy(
          from = file.path(path, hits[1]),
          to = file.path(folder, paste0(name, ext)),
          overwrite = TRUE
        )
      }
    }
  }
  local(command = "documentclass", ext = ".cls")
  local(command = "usepackage", ext = ".sty")
  local(command = "RequirePackage", ext = ".sty")
  local(command = "bibliographystyle", ext = ".bst")
  # the bibliography: one bib.bib
  bib <- character(length = 0L)
  for (command in c("addbibresource", "bibliography")) {
    calls <- gregexpr(
      pattern = paste0("\\\\", command, "(\\[[^]]*\\])?\\{[^}]*\\}"),
      text = text
    )
    found <- regmatches(x = text, m = calls)[[1]]
    if (length(x = found) > 0) {
      names <- trimws(
        x = unlist(
          x = strsplit(
            x = sub(
              pattern = "^.*\\{([^}]*)\\}$",
              replacement = "\\1",
              x = found
            ),
            split = ","
          )
        )
      )
      bib <- c(
        bib,
        vapply(
          X = names,
          FUN = function(name) {
            .LatexCleanFind(
              name = name,
              path = path,
              files = files,
              ext = ".bib"
            )
          },
          FUN.VALUE = character(length = 1L),
          USE.NAMES = FALSE
        )
      )
      replacement <- if (command == "addbibresource") {
        "\\addbibresource{bib.bib}"
      } else {
        "\\bibliography{bib}"
      }
      regmatches(x = text, m = calls) <- list(
        c(replacement, rep(x = "", times = length(x = found) - 1L))
      )
    }
  }
  list(
    text = text,
    bib = unique(x = bib[!is.na(x = bib)]),
    missing = missing
  )
}
