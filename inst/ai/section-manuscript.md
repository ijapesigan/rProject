
## Manuscript

- Sources are `.setup/latex/*.Rtex` (knitr). The manuscript is the
  `*-manuscript*.Rtex` file; supplements and notes sit beside it.
- Build with `make latex` (or `make pdf` for a clean build). Never edit the
  generated `.tex` or anything in `.setup/latex/pdf/`.
- `make latexclean` (`FILE=<stem>` for one document) writes a copy for
  co-authors or a journal in `.setup/latex/clean/<stem>/` (private): the `.tex`
  with the changes accepted and no comments or notes, its figures and styles,
  the cited references, the PDF and the tracked PDF, and a zip.
  The folder is generated and stays on the machine.
- After the user says a round was submitted, `make submitted ROUND=<name>`
  (`JOURNAL=`, `ID=`; `FILE=<stem>` for some documents) archives what the
  journal received in `.setup/submitted/YYYY-MM-DD-<round>/` (private): the
  clean PDFs, the tracked PDFs that show changes, the zips, and a README with
  the private commit, the share commits, the image, and the SHA-256 of each
  file. Run `make latexclean` first; send the folder with the change set. A
  round is final: never edit or replace its folder (a correction is a new
  round).
- Follow `.setup/ai/style/manuscript.md` for all manuscript prose, abstracts,
  cover letters, and responses to reviewers.
- Track edits with the `changes` package without an `id`; never use an "AI" id.
  `.setup/latex/sty/rproject-revision.sty` loads it, and gives the response
  letter its page numbers (`.setup/ai/style/latex.md`, "Revisions").
- Every number in the text comes from `make` output; never type results by hand.
- References come from `bib.bib`, built from the `lib-*` repositories; never
  invent a citation.
- A reference missing from `bib.bib` is never added to this project: note its
  DOI under "Missing references" in `.setup/ai/plan.md` and ask the user. It
  goes into the right `lib-*` repository first (`LibAdd()`), then into this
  project with `make bibrproject` after the user publishes it.
- When the user works on the text, check the citations against the `lib-*`
  library and point out gaps: recent or key works the library lacks (found
  with Undermind, Consensus, or PubMed, never from memory).
