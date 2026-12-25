#' Compile Output of `LatexKnit`
#'
#' Runs `latexmk` on every `.tex` file, with 10 million extra words of
#' pdfTeX high memory (`extra_mem_top`), so that a long bibliography
#' compiles. A document whose last run failed (fatal error, TeX capacity
#' exceeded) stops `make latex` in GitHub Actions and gives a warning
#' locally: `latexmk -f` would otherwise leave a stub PDF and succeed.
#'
#' @author Ivan Jacob Agaloos Pesigan
#'
#' @inheritParams LibPaths
#' @param clean Logical.
#'   Clean `latexmk` output except `*.pdf`
#' @param file Character string or `NULL`.
#'   One document (its name without the extension); `NULL` for all.
#' @return Called for its side effects; the value is not meaningful.
#' @examples
#' \dontrun{
#' LatexCompile(path = getwd())
#' }
#' @export
LatexCompile <- function(path,
                         clean = FALSE,
                         file = NULL) {
  if (!tinytex::check_installed(pkgs = "latexmk")) {
    tinytex::tlmgr_install(pkgs = "latexmk")
  }
  latexmkrc <- system.file(
    "latexmk",
    "latexmkrc",
    package = "rProject"
  )
  # a latexmkrc the project keeps (Overleaf) is never removed afterwards
  latexmkrc_new <- !file.exists(file.path(path, "latexmkrc"))
  file.copy(
    from = latexmkrc,
    to = path
  )
  detritus <- Detritus(path = path)
  tex_folder <- detritus$tex_folder
  pdf_folder <- file.path(
    path,
    ".setup",
    "latex",
    "pdf"
  )
  dir.create(
    path = pdf_folder,
    showWarnings = FALSE,
    recursive = TRUE
  )
  dot_gitignore_file <- file.path(
    pdf_folder,
    ".gitignore"
  )
  if (!file.exists(dot_gitignore_file)) {
    dot_gitignore <- c(
      "*",
      "*/",
      "!*.pdf",
      "!.gitignore",
      "!bib.bib"
    )
    con <- file(description = dot_gitignore_file)
    writeLines(
      text = dot_gitignore,
      con = con,
      sep = "\n"
    )
    close(con = con)
  }
  # the .tex files listed in R, not by a shell glob
  tex_files <- list.files(
    path = tex_folder,
    pattern = "\\.tex$",
    full.names = TRUE
  )
  if (!is.null(x = file)) {
    tex_files <- tex_files[
      tools::file_path_sans_ext(x = basename(path = tex_files)) == file
    ]
  }
  if (length(x = tex_files) > 0) {
    try(
      expr = system2(
        command = "latexmk",
        args = c(
          "-f",
          "-pdf",
          "-interaction=nonstopmode",
          paste0("-output-directory=", .ShellQuote(x = pdf_folder)),
          .ShellQuote(x = tex_files)
        ),
        # a long bibliography (lib-apa) is tokens, which use pdfTeX's high
        # memory: extra_mem_top adds to it; extra_mem_bot would not help
        env = "extra_mem_top=10000000"
      )
    )
    failed <- .LatexLogCheck(
      logs = file.path(
        pdf_folder,
        sub(
          pattern = "\\.tex$",
          replacement = ".log",
          x = basename(path = tex_files)
        )
      )
    )
    if (length(x = failed) > 0) {
      problem <- paste0(
        "\n\nLaTeX failed (a stub PDF or none): ",
        paste(basename(path = failed), collapse = ", "),
        ". See the log.\n\n"
      )
      if (identical(x = Sys.getenv(x = "GITHUB_ACTIONS"), y = "true")) {
        stop(problem, call. = FALSE)
      } else {
        warning(problem, call. = FALSE)
      }
    }
  }
  if (clean) {
    invisible(
      x = lapply(
        X = c(
          "\\.tex$",
          "\\.xml$",
          "\\.out$",
          "\\.log$",
          "\\.fls$",
          "\\.fdb_latexmk$",
          "\\.ent$",
          "\\.blg$",
          "\\.bcf$",
          "\\.bbl$",
          "\\.aux$"
        ),
        FUN = function(x) {
          invisible(
            x = lapply(
              X = list.files(
                path = pdf_folder,
                pattern = x,
                full.names = TRUE,
                all.files = TRUE
              ),
              FUN = unlink
            )
          )
        }
      )
    )
    unlink(
      x = paste0(
        tex_folder,
        "/tex-fig-*"
      ),
      recursive = TRUE
    )
  }
  if (latexmkrc_new) {
    unlink(x = file.path(path, "latexmkrc"))
  }
  bib_dot_bib <- file.path(
    path,
    ".setup",
    "latex",
    "bib",
    "bib.bib"
  )
  if (file.exists(bib_dot_bib)) {
    file.copy(
      from = bib_dot_bib,
      to = pdf_folder
    )
  }
}
