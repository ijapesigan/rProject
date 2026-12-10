## ---- test-rProject-load-compiled
lapply(
  X = 1,
  FUN = function(i,
                 text) {
    # Load() of the template, in a project with a registered .Call routine
    source <- system.file(
      "template",
      "common",
      "dot-setup",
      "load",
      "load.R",
      package = "rProject"
    )
    project <- function() {
      root <- .TestProject(name = "loadPkg")
      dir.create(path = file.path(root, "src"))
      writeLines(
        text = c(
          "#include <Rinternals.h>",
          "#include <R_ext/Rdynload.h>",
          "SEXP loadPkg_one(void) { return Rf_ScalarInteger(1); }",
          "static const R_CallMethodDef calls[] = {",
          "  {\"_loadPkg_one\", (DL_FUNC) &loadPkg_one, 0}, {NULL, NULL, 0}",
          "};",
          "void R_init_loadPkg(DllInfo *dll) {",
          "  R_registerRoutines(dll, NULL, calls, NULL, NULL);",
          "}"
        ),
        con = file.path(root, "src", "loadPkg.c")
      )
      root
    }
    rproj <- function(root) {
      list(
        find_file = function(...) {
          file.path(root, ...)
        }
      )
    }
    env <- new.env()
    sys.source(file = source, envir = env)
    testthat::test_that(
      desc = paste(text, "says so when the code is not compiled"),
      code = {
        root <- project()
        testthat::expect_message(
          object = env$Load(rproj = rproj(root = root)),
          regexp = "the compiled code is not loaded"
        )
        unlink(x = dirname(path = root), recursive = TRUE)
      }
    )
    testthat::test_that(
      desc = paste(text, "makes the registered routines available (slow)"),
      code = {
        .SkipSlow()
        testthat::skip_on_os(os = "windows")
        root <- project()
        src <- file.path(root, "src")
        dll <- file.path(src, paste0("loadPkg", .Platform$dynlib.ext))
        system2(
          command = file.path(R.home(component = "bin"), "R"),
          args = c(
            "CMD", "SHLIB", "-o", shQuote(string = dll),
            shQuote(string = file.path(src, "loadPkg.c"))
          ),
          stdout = FALSE,
          stderr = FALSE
        )
        testthat::skip_if_not(condition = file.exists(dll))
        env$Load(rproj = rproj(root = root))
        routine <- get(x = "_loadPkg_one", envir = globalenv())
        testthat::expect_equal(
          object = do.call(what = ".Call", args = list(routine)),
          expected = 1L
        )
        rm(list = "_loadPkg_one", envir = globalenv())
        dyn.unload(x = dll)
        unlink(x = dirname(path = root), recursive = TRUE)
      }
    )
  },
  text = "test-rProject-load-compiled"
)
