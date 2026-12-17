## Scope: talk

The talks (`talks*` projects): events, dates, and decks.

- `talks.tsv`: one row per talk (`item` is a short name).
  `state`: `invited`, `accepted`, `drafting`, `ready`, `given`, `dropped`.
  Its own columns: `event`, `date`, `venue`, `deck` (the project that holds the slides).
- "talk status": `make organize`; report the talks of the next 90 days first.
- Slides are written in the deck's project, under its `talks.md` style.
