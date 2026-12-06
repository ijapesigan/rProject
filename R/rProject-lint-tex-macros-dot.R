.LintTexMacros <- function(path) {
  .LintTexScan(
    path = path,
    # \renewcommand{\baselinestretch} changes a setting, not a macro
    pattern = paste0(
      "\\\\(newcommand|renewcommand|providecommand|DeclareMathOperator)",
      "\\b(?!\\{?\\\\baselinestretch\\b)"
    ),
    rule = "tex-macro",
    message = "no macros outside .setup/latex/preamble/",
    preamble = FALSE
  )
}
