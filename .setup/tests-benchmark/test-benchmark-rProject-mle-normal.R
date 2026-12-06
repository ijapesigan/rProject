## ---- test-benchmark-rProject-mle-normal
# Times stats::optim() against the closed form.
# The test is the agreement; the times are printed, never tested.
lapply(
  X = 1,
  FUN = function(i,
                 text,
                 reps) {
    data_env <- new.env()
    rproj <- rprojroot::is_rstudio_project
    load(
      file = rproj$find_file("data", "normal.rda"),
      envir = data_env
    )
    x <- data_env$normal$x
    Optim <- function() {
      stats::optim(
        par = c(0, 1),
        fn = function(par) {
          -sum(
            stats::dnorm(
              x = x,
              mean = par[1],
              sd = sqrt(x = par[2]),
              log = TRUE
            )
          )
        },
        method = "L-BFGS-B",
        lower = c(-Inf, 1e-8)
      )$par
    }
    ClosedForm <- function() {
      mu <- mean(x = x)
      c(mu, mean(x = (x - mu)^2))
    }
    elapsed <- vapply(
      X = list(optim = Optim, closed_form = ClosedForm),
      FUN = function(fun) {
        system.time(
          expr = for (r in seq_len(length.out = reps)) {
            fun()
          }
        )[["elapsed"]]
      },
      FUN.VALUE = numeric(length = 1)
    )
    cat("Seconds for", reps, "replications:\n")
    print(x = elapsed)
    testthat::test_that(
      desc = paste(text, "the two agree"),
      code = {
        testthat::expect_equal(
          object = Optim(),
          expected = ClosedForm(),
          tolerance = 1e-3
        )
      }
    )
  },
  text = "test-benchmark-rProject-mle-normal",
  reps = 100
)
