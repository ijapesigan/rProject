#' Data Analysis - Maximum Likelihood Estimates of a Normal Sample
#'
#' Reads `data/normal.rda`.
#' Writes `.setup/data-dependencies/mle_normal.rda`, which the documents load,
#' and `.setup/data-analysis/data-analysis-mle-normal.txt`.
DataAnalysisMLENormal <- function() {
  rproj <- rprojroot::is_rstudio_project
  data_env <- new.env()
  load(
    file = rproj$find_file(
      "data",
      "normal.rda"
    ),
    envir = data_env
  )
  x <- data_env$normal$x
  neg_log_likelihood <- function(par) {
    -sum(
      stats::dnorm(
        x = x,
        mean = par[1],
        sd = sqrt(x = par[2]),
        log = TRUE
      )
    )
  }
  opt <- stats::optim(
    par = c(
      mu = 0,
      sigmasq = 1
    ),
    fn = neg_log_likelihood,
    method = "L-BFGS-B",
    lower = c(-Inf, 1e-8),
    upper = c(Inf, Inf),
    hessian = TRUE
  )
  mle_normal <- list(
    est = opt$par,
    vcov = solve(a = opt$hessian)
  )
  output_dir <- rproj$find_file(
    ".setup",
    "data-dependencies"
  )
  dir.create(
    path = output_dir,
    showWarnings = FALSE,
    recursive = TRUE
  )
  save(
    mle_normal,
    file = file.path(
      output_dir,
      "mle_normal.rda"
    ),
    version = 3
  )
  utils::capture.output(
    opt,
    file = rproj$find_file(
      ".setup",
      "data-analysis",
      "data-analysis-mle-normal.txt"
    )
  )
}
DataAnalysisMLENormal()
rm(DataAnalysisMLENormal)
