
## Package

- Every exported function has roxygen documentation and tests.
- `make all` runs the checks; fix every error, warning, and note.
- Keep the R style rules from your global instructions (BigCamelCase, one
  function per file, internal `.Foo` functions in `R/<pkg>-<name>-dot.R`).
- Keep every line of R code and roxygen at 80 characters or fewer, and leave no
  `lintr` finding: the public CI lint fails on any finding. `make lint` stops on
  every finding (the lint gate; findings in locked copies of another library are
  only counted), and `make verify` checks the line length of the pushed files;
  `LINTR_ERROR_ON_LINT=false` switches both off. Silence a finding only with
  `# nolint: <linter>. Reason: <why>.`
