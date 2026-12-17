## Scope: man

The manuscripts (`man*` projects): where each stands, what comes next, and with whom.

- `tracker.tsv`: one row per manuscript (`item` is the project).
  `state`: `drafting`, `co-authors`, `submitted`, `revision`, `accepted`, `published`, `dropped`.
  Its own columns: `journal`, `submitted` (date), `coauthors`, `share` (the share repository, or `none`).
- "man status": `make organize`, then for each open row the private repository's last commit and any share pending
  (`<work>/share/<project>/`); report one line each and update `updated` only with the user's approval.
- Reviews, decision letters, and co-author files go in `inbox/`; file them into the manuscript project
  (`.setup/notes/`) through its own send.
- Prose is never written here: drafts belong in the manuscript's `.Rtex`, under its own `manuscript.md` style.
