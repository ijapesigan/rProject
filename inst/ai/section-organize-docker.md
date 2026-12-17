## Scope: docker

The container images (`docker-*` projects and the `.sif` images built from them).

- `images.tsv`: one row per image (`item` is the image).
  `state`: `current`, `stale`, `building`, `retired`.
  Its own columns: `recipe` (the project), `built` (date), `size`, `users` (the projects that use it).
- "image status": `make organize`, then the last build of each open row (the project's CI runs);
  report one line each.
- Images are built by their own projects ("build sif" in rProject); nothing is built here.
