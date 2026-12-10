.LintRArgName <- function(code,
                          kids,
                          head) {
  # the name of the function a call calls, or "call" when it has none
  # (a call of a call, x[[1]](...))
  heads <- kids[[as.character(x = code$id[head])]]
  name <- code$text[heads[code$token[heads] == "SYMBOL_FUNCTION_CALL"]]
  ifelse(
    test = length(x = name) == 1L,
    yes = name,
    no = "call"
  )
}
