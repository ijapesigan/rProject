.OrganizeScopes <- function(root) {
  # the scopes of an organize project: the folders once/organize-<scope>/
  # of the template root (inst/template/)
  sub(
    pattern = "^organize-",
    replacement = "",
    x = list.files(
      path = file.path(root, "once"),
      pattern = "^organize-"
    )
  )
}
