## ---- test-external-rProject-mle-normal
# The saved estimates (.setup/data-dependencies/mle_normal.rda)
# against the closed form.
# The test loads its data: the documents load theirs in knitr's environment,
# which a sourced test does not see.
lapply(
  X = 1,
  FUN = function(i,
                 text) {
    data_env <- new.env()
    rproj <- rprojroot::is_rstudio_project
    load(
      file = rproj$find_file("data", "normal.rda"),
      envir = data_env
    )
    load(
      file = rproj$find_file(
        ".setup",
        "data-dependencies",
        "mle_normal.rda"
      ),
      envir = data_env
    )
    normal <- data_env$normal
    mle_normal <- data_env$mle_normal
    n <- nrow(x = normal)
    mu <- mean(x = normal$x)
    sigmasq <- sum((normal$x - mu)^2) / n
    testthat::test_that(
      desc = paste(text, "estimates"),
      code = {
        testthat::expect_equal(
          object = mle_normal$est,
          expected = c(mu = mu, sigmasq = sigmasq),
          tolerance = 1e-3
        )
      }
    )
    testthat::test_that(
      desc = paste(text, "standard errors"),
      code = {
        testthat::expect_equal(
          object = unname(obj = sqrt(x = diag(x = mle_normal$vcov))),
          expected = sqrt(x = c(sigmasq / n, 2 * sigmasq^2 / n)),
          tolerance = 1e-3
        )
      }
    )
  },
  text = "test-external-rProject-mle-normal"
)
