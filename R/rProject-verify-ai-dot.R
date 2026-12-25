.VerifyAI <- function(path,
                      private) {
  # the files AI() writes (AGENTS.md, CLAUDE.md,
  # .github/copilot-instructions.md) are generated, private, and local:
  # not listed and not sent. One that the private repository has (a project
  # that kept its own, such as an infra project) and that differs from the
  # project's is "different", so that the next send replaces it: the
  # repository and its Overleaf mirror must not keep a stale copy. One
  # that the repository does not have stays local, and a missing local one
  # is not a deletion
  files <- c("AGENTS.md", "CLAUDE.md", ".github/copilot-instructions.md")
  files <- files[
    file.exists(file.path(private, files)) &
      file.exists(file.path(path, files))
  ]
  status <- vapply(
    X = files,
    FUN = function(file) {
      .VerifyCompare(
        path = path,
        private = private,
        file = file
      )
    },
    FUN.VALUE = character(length = 1)
  )
  status[status == "different"]
}
