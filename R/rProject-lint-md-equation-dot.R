.LintMdEquation <- function(path) {
  # a bare display environment outside $$ ... $$ and outside a code block:
  # two KaTeX scripts of the pkgdown site typeset it, and the second stops
  .LintMdScan(
    path = path,
    pattern = "^\\s*\\\\begin\\{(equation|align|gather|multline)\\*?\\}",
    rule = "md-equation",
    message = paste(
      "display math in $$ ... $$",
      "(a bare environment breaks KaTeX on pkgdown)"
    )
  )
}
