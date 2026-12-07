
## CV

- The project is private: no public repository
  (`.setup/repo/public-github.md` is `none`), and `make auto` refuses to run.
- The entries are data, one file per kind in `.setup/cv/`; the documents in
  `.setup/latex/*.Rtex` never hold an entry.
- Published papers come from `bib.bib`, built from the `lib-*` repositories.
  Unpublished papers are in `.setup/cv/pipeline.bib`; an entry moves to its
  `lib-*` repository when the paper is published.
- Never invent or complete an entry from memory. When two sources differ (a
  year, a page, an author), list the difference for the user to settle.
- `make latex YEAR=<year>` sets the year of the annual report.
