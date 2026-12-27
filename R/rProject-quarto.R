#' Render Quarto Project
#'
#' @author Ivan Jacob Agaloos Pesigan
#'
#' @inheritParams LibPaths
#' @inheritParams Bib
#'
#' @return Called for its side effects; the value is not meaningful.
#' @examples
#' \dontrun{
#' Quarto(path = getwd())
#' }
#' @export
Quarto <- function(path) {
  qmd_files <- list.files(
    path = file.path(
      path,
      ".setup",
      "quarto"
    ),
    pattern = "\\.qmd$",
    full.names = TRUE,
    all.files = TRUE
  )
  qmd_files <- c(
    qmd_files,
    list.files(
      path = file.path(
        path
      ),
      pattern = "\\.qmd$",
      full.names = TRUE,
      all.files = TRUE
    )
  )
  if (length(x = qmd_files) > 0) {
    prerender <- file.path(
      path,
      ".setup",
      "quarto",
      "r-script",
      "prerender.R"
    )
    if (file.exists(prerender)) {
      source(file = prerender)
    } else {
      message(
        paste(
          prerender,
          "not found."
        )
      )
    }
    quarto <- file.path(
      path,
      ".setup",
      "quarto",
      "_quarto.yml"
    )
    if (file.exists(quarto)) {
      bib <- file.path(
        path,
        ".setup",
        "quarto",
        "bib",
        "quarto.bib"
      )
      if (!file.exists(bib)) {
        Bib(
          path = path,
          bib_lib = FALSE
        )
      }
      # _quarto.yml names the local style (.setup/quarto/bib/apa.csl)
      .BibCsl(path = path)
      # a _quarto.yml that names quarto.bib cannot render without it
      needs_bib <- any(
        grepl(
          pattern = "quarto.bib",
          x = readLines(con = quarto, warn = FALSE),
          fixed = TRUE
        )
      )
      if (needs_bib && !file.exists(bib)) {
        stop(
          paste0(
            "\n\nNo bib.bib, so no ",
            bib,
            ".\nCopy .setup/latex/bib/bib.bib from rProject, or run",
            " make bibrproject (it builds the file from the lib-* projects),",
            " then rerun make quarto.\n\n"
          ),
          call. = FALSE
        )
      }
      file.copy(
        from = quarto,
        to = path
      )
      quarto::quarto_render(
        input = path
      )
      on.exit(
        expr = unlink(
          x = file.path(
            path,
            "_quarto.yml"
          )
        ),
        add = TRUE
      )
    } else {
      message(
        paste(
          quarto,
          "not found."
        )
      )
    }
  } else {
    message(
      paste0(
        "No \'qmd\' files found in",
        " ",
        path,
        " ",
        "or",
        " ",
        file.path(
          path,
          ".setup",
          "quarto"
        ),
        "."
      )
    )
  }
}
