
## Review

A peer review for a journal or a book. These rules win over the rest of this file.

- **Never open, read, search, list, copy, or upload anything in `confidential/`** (the manuscript, the response letter,
  the proof), with any tool or shell command. Do not ask the user to paste it. If its text reaches you another way, stop and say so.
- **Local only:** no git, no GitHub, no Overleaf copy of the manuscript. There is no log, send, verify, share, or PUB;
  those `make` targets refuse to run. Never name the manuscript or its number in another project's files.
- Help only with the reviewer's own text, when asked: wording, structure, and checking a comment's logic.
  The assessment and the recommendation are the reviewer's. Never write a comment from guesses about the manuscript.
- Read `AI-Policy` in `.setup/review/review.dcf` first. If it says `not checked`, ask the user to check the venue's policy.
- Send or submit nothing without the user's yes.
- `.setup/latex/r<round>-comments-to-the-authors.tex` and `-editor.tex`: the reports, one pair per round. `make review` compiles them.
- `.setup/review/review.dcf`: the dates and the state; dates as YYYY-MM-DD.
  `Status`: `invited`, `accepted`, `submitted`, `revision invited`, `done`, `declined`.
  `make reviewindex` lists every review in `<work>/Review-index.md`.
- A review for an NIH study section, or another funder that bars AI in peer review, is never a project here.
