
## Infra

This project holds machines, dotfiles, and tools: infrastructure without an R package.
The design is rProject's `.setup/ai/specs/2026-12-22-standardize-existing.md` (type `infra`).

- The project is private: no public repository
  (`.setup/repo/public-github.md` is `none`), and `make auto` and `make release` refuse to run.
- It has the shared layer only (`project.R`, `.setup/repo/`, `ai`, `logs`, `todo`, `notes`, the `Makefile`,
  `send.sh`, and verify): no `R/`, `tests/`, `man/`, or pkgdown site, and no LaTeX preamble, knitr scripts,
  `load.R`, or `texHelper` (`make all` is `project`, `pkg`, and `lint`).
- Its own folders: `machines/` (per-machine files and scripts) and `doc/` (the design document, plain `.tex`,
  built with `latexmk`).
- Secrets never enter the project: write placeholders and names only (no tokens, keys, passwords, or Wi-Fi
  credentials), in files, scripts, and logs.
- Never commit `.setup/notes/claude.txt`, photos, or videos.
- Change here first, commit (`send.sh`), then apply on the machine: a machine is never changed ahead of the project.
