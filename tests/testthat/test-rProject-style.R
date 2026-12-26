## ---- test-rProject-style
lapply(
  X = 1,
  FUN = function(i,
                 text) {
    testthat::skip_on_cran()
    testthat::skip_if_not_installed(pkg = "styler")
    .SkipUnlessSiteLibrary(pkgs = c("styler", "distro"))
    state <- .TestState()
    root <- .TestProject(pattern = "project with space ")
    writeLines(text = "x<-c( 1,2 )", con = file.path(root, "R", "a.R"))
    testthat::test_that(
      desc = paste(text, "styles R code"),
      code = {
        suppressMessages(expr = Style(path = root))
        testthat::expect_equal(
          object = readLines(con = file.path(root, "R", "a.R")),
          expected = "x <- c(1, 2)"
        )
      }
    )
    testthat::test_that(
      desc = paste(text, "leaves the locked copies of another library"),
      code = {
        deps <- file.path(root, ".setup", "r-dependencies", "libA")
        dir.create(path = deps, recursive = TRUE)
        ugly <- c("F<-function( a,b ){", "  c( a,b )", "}")
        copies <- c(
          file.path(deps, "libA-f.R"),
          file.path(deps, "other.R"),
          file.path(root, "R", "libA-f.R"),
          file.path(root, "R", "other.R")
        )
        for (file in copies) {
          writeLines(text = ugly, con = file)
        }
        writeLines(text = "y<-c( 1,2 )", con = file.path(root, "R", "b.R"))
        testthat::expect_setequal(
          object = .StyleLocked(path = root),
          expected = c(
            ".setup/r-dependencies/libA/libA-f.R",
            ".setup/r-dependencies/libA/other.R",
            "R/libA-f.R",
            "R/other.R"
          )
        )
        suppressMessages(expr = Style(path = root))
        for (file in copies) {
          testthat::expect_equal(
            object = readLines(con = file),
            expected = ugly
          )
        }
        testthat::expect_equal(
          object = readLines(con = file.path(root, "R", "b.R")),
          expected = "y <- c(1, 2)"
        )
        unlink(
          x = file.path(root, ".setup", "r-dependencies"),
          recursive = TRUE
        )
        unlink(x = file.path(root, "R", c("libA-f.R", "other.R", "b.R")))
      }
    )
    testthat::test_that(
      desc = paste(text, "formats C++ with clang-format (Google style)"),
      code = {
        testthat::skip_on_os(os = "windows")
        testthat::skip_if(condition = Sys.which(names = "clang-format") == "")
        dir.create(path = file.path(root, "src"))
        writeLines(
          text = "int  f( int x ){return x;}",
          con = file.path(root, "src", "a.cpp")
        )
        writeLines(
          text = "int  keep( ){}",
          con = file.path(root, "src", "RcppExports.cpp")
        )
        suppressMessages(expr = Style(path = root))
        testthat::expect_equal(
          object = readLines(con = file.path(root, "src", "a.cpp")),
          expected = "int f(int x) { return x; }"
        )
        testthat::expect_equal(
          object = readLines(con = file.path(root, "src", "RcppExports.cpp")),
          expected = "int  keep( ){}"
        )
      }
    )
    .TestRestore(state = state)
    unlink(x = dirname(path = root), recursive = TRUE)
  },
  text = "test-rProject-style"
)
