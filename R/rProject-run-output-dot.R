.RunOutput <- function(files,
                       private) {
  # TRUE for the run output of simulations (.sim/output/, .sim/logs/): never
  # listed, sent, or measured, but for a file that is committed in the
  # private repository. Committed is read from git: the folder of the clone
  # may hold copies that a stopped send left there, which its .gitignore
  # hides. The .sim/.gitignore is not the rule: it shapes the public export
  # and ignores scripts that the private repository keeps
  out <- grepl(pattern = "^\\.sim/(output|logs)(/|$)", x = files)
  if (any(out) && file.exists(file.path(private, ".git"))) {
    committed <- .VerifyGit(
      private = private,
      args = c(
        "-c",
        "core.quotepath=off",
        "ls-tree",
        "-r",
        "--name-only",
        "HEAD",
        "--",
        ".sim/output",
        ".sim/logs"
      )
    )
    out <- out & !(files %in% committed)
  }
  out
}
