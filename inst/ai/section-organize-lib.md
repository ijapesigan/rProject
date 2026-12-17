## Scope: lib

The inbox of the `lib-*` repositories: PDFs, `.bib`, `.ris`, and other files to file.

### "lib inbox"

1. Check this clone against GitHub (`git fetch`, `git status`). `<work>` is the parent folder.
2. For each file in `inbox/`: identify it (DOI, arXiv id, ISBN, title), and look for it in the
   `<work>/lib-*` entries and their `.verify/.setup/notes/`.
3. Write `tables/YYYY-MM-DD-inbox.tsv` (file, action, repository, key, questions), and wait for approval.
4. File the approved rows: `LibAdd()` (rProject, in `docs.sif`), the full text as
   `.setup/notes/<ext>/<repo>-<key>.<ext>`, `LibFormat()`, `LibCheck()`, one log and one send per `lib-*` repository.
5. A filed file leaves `inbox/` with a row in `filed.tsv` (date, file, sha256, repository, key, commit).

### Rules

- A published proceedings paper is `@Article`; a preprint with no published version is `@Unpublished`.
  Look for the published version first.
- Books are split by chapter. An EPUB is filed only when there is no PDF.
- Do not open personal documents beyond what identifies them.
- No force push. When the repository passes about 500 MB, say so.
