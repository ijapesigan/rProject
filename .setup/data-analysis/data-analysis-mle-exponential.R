#' Data Analysis - Maximum Likelihood Estimate of an Exponential Sample
#'
#' Reads `.setup/data-raw/exponential.csv`.
#' Writes `.setup/data-analysis/data-analysis-mle-exponential.txt`.
DataAnalysisMLEExponential <- function() {
  rproj <- rprojroot::is_rstudio_project
  x <- utils::read.csv(
    file = rproj$find_file(
      ".setup",
      "data-raw",
      "exponential.csv"
    ),
    strip.white = TRUE
  )$x
  # lambda is the mean
  neg_log_likelihood <- function(par) {
    length(x = x) * log(x = par) + sum(x / par)
  }
  opt <- stats::optim(
    par = c(
      lambda = 1
    ),
    fn = neg_log_likelihood,
    method = "L-BFGS-B",
    lower = 1e-2
  )
  utils::capture.output(
    opt,
    file = rproj$find_file(
      ".setup",
      "data-analysis",
      "data-analysis-mle-exponential.txt"
    )
  )
}
DataAnalysisMLEExponential()
rm(DataAnalysisMLEExponential)
