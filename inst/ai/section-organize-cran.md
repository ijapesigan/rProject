## Scope: cran

The packages for CRAN (`cran-*` projects): releases, submissions, and checks.

- `queue.tsv`: one row per package (`item` is the package).
  `state`: `developing`, `ready`, `submitted`, `accepted`, `archived`.
  Its own columns: `version`, `submitted` (date), `cran` (the CRAN state or check result), `revdeps`.
- "cran status": `make organize`, then for each open row the CRAN check page and the incoming queue;
  report one line each.
- A submission is made by the user. Record its date and version only after the user says it was sent.
