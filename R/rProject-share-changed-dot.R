.ShareChanged <- function(path,
                          clone,
                          stem) {
  # the files of <stem>/ that the share repository changed after the last
  # share or port (.setup/repo/share-state.tsv): edits to port. The PDFs
  # and the Word copy are left out. It reads what share.sh last fetched.
  # Empty for a document that was never shared
  base <- .ShareState(path = path, stem = stem)
  changed <- character(length = 0L)
  if (!is.na(x = base)) {
    changed <- .VerifyGit(
      private = clone,
      args = c(
        "diff", "--name-only", base, "@{upstream}", "--", stem,
        .ShareExclude(stem = stem)
      )
    )
  }
  changed
}
