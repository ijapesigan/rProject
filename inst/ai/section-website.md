
## Website

This project is a Quarto website. The design is rProject's `.setup/ai/specs/2026-12-30-website-type.md`.

- The project's own files: `_quarto.yml`, the pages (`*.qmd`), `data/`, `images/`, `scripts/`, and `styles/site.scss`.
  `Template()` writes `styles/psu.scss`, `styles/psu-dark.scss`, the `Makefile`, and the workflow: change those in rProject.
- `make data` writes `data/` from the pushed state of the other projects; `make website` renders `_site/`;
  `make websitecheck` checks it. Never edit `_site/`.
- **The sources are public**: the pages, `data/`, `images/`, `scripts/`, and `styles/`, comments included. Nothing private
  goes in them. `.setup/` other than the scripts, `AGENTS.md`, and `CLAUDE.md` stay private.
- The privacy check of `scripts/check.R` needs the private project it compares with: it runs before each release, never in
  the workflow (`CHECK_PRIVACY=skip`, set only there).
- Published by `.sim/make.sh` on the user's word, as every public project; the workflow deploys to the branch `gh-pages`.
- Every image has alt text; text and links keep a contrast of at least 4.5 in light and dark.
- Quarto applies the settings of the `.scss` files from last to first: `psu-dark.scss` is listed before `psu.scss` to
  override it.
