## ---- test-rProject-lock-sha256-dot
lapply(
  X = 1,
  FUN = function(i,
                 text) {
    testthat::test_that(
      desc = paste(text, "gives the SHA-256 of a file, and nothing else"),
      code = {
        file <- tempfile(pattern = "sha 256 ")
        writeBin(object = charToRaw(x = "abc"), con = file)
        testthat::expect_identical(
          object = .LockSha256(file = file),
          expected = paste0(
            "ba7816bf8f01cfea414140de5dae2223",
            "b00361a396177a9cb410ff61f20015ad"
          )
        )
        unlink(x = file)
      }
    )
    testthat::test_that(
      desc = paste(text, "gives NA for a file that does not exist"),
      code = {
        testthat::expect_identical(
          object = .LockSha256(file = tempfile(pattern = "none")),
          expected = NA_character_
        )
      }
    )
  },
  text = "test-rProject-lock-sha256-dot"
)
