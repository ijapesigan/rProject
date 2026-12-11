.ShareDir <- function(path) {
  # the clone of the share repository: <work>/share/<project>, outside the
  # project (next to upload/), so lint, the secret scan, and Verify() never
  # see it
  file.path(
    dirname(path = normalizePath(path = path)),
    "share",
    .VerifyProject(path = path)
  )
}
