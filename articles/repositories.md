# Repositories: Private, Mirror, Overleaf, Share, and Public

A project lives in up to five places. Only one of them, the private
GitHub repository, is where work happens; the others receive from it.
This vignette says what each is for, who writes to it, and which
projects have which.

## The five places

| Place | Holds | Written by | Recorded in |
|----|----|----|----|
| Private repository (GitHub) | everything, including the private folders | `send.sh` | `.setup/repo/private-github.md` |
| Mirror (a second private repository) | the same commits | `send.sh`, `rp mirror` | `.setup/repo/private-mirror.md` |
| Overleaf mirror | the same files, for editing in the browser | the user, by Overleaf’s GitHub sync | `.setup/repo/private-overleaf.md` |
| Share repository | clean copies of manuscripts, for co-authors | `share.sh` | `.setup/repo/share-github.md` |
| Public repository | the public export and the built sites | the project’s `.sim/make.sh` | `.setup/repo/public-github.md` |

A file in `.setup/repo/` holds one line: the address, or `none`.
`.setup/repo/` is private.

```text
                send.sh                     send.sh, rp mirror
   folder  -------------->  private (GitHub)  -------------->  mirror
                               |      ^
               .sim/make.sh    |      |   GitHub sync (the user)
                               v      v
                            public   Overleaf
```

## The private repository

The private repository is canonical: history and state are read from it.
`.verify/` in the folder is a clone of it, used to check every push. The
private folders (`.setup/ai/`, `.setup/logs/`, `.setup/data-private/`,
`.setup/todo/`, `AGENTS.md`, `CLAUDE.md`, `.claude/`) exist only here,
in the mirror, and in the Overleaf mirror.

Every file stays under 50 MB. Larger data goes to the project’s private
data repository as release assets (`rp data put`, `rp data get`,
`rp data status`), and `.setup/repo/local-only.tsv` lists what is on one
machine on purpose and where its real copy is.

## The mirror

The mirror is a backup that only receives. Nothing is ever pulled from
it, so the two repositories cannot diverge.

- `.setup/repo/private-mirror.md` holds its address, for example
  `git@<host>:<group>/<project>.git`; `none` or a missing file means no
  mirror.
- After a passing verify, `send.sh` pushes the sent commit there and
  prints `send.sh: mirror at <sha> (<address>)`.
- A mirror that cannot be reached never fails a send:
  `send.sh: mirror NOT pushed (<address>): rp mirror, later`.
- `rp mirror` pushes what the mirror lacks (after a failed push, or
  after pushes that reached GitHub another way, such as from Overleaf);
  `rp mirror --check` only reports. `rp mirror all` does it for every
  project (with `--check`: only reports), and `rp start` names a mirror
  that is behind.
- `share.sh` does the same for a share repository whose mirror is in
  `.setup/repo/share-mirror.md`.
- Only the main branch of the private repository is mirrored. Public
  repositories are not.
- The push uses an SSH key of its own, registered with the mirror’s
  account. No token is involved.
- On a GitLab server, the first push to a path creates the project,
  private. A personal namespace may cap the number of projects; a group
  does not, so the mirrors live in one group.

## The Overleaf mirror

Overleaf’s GitHub sync is a convenience for editing in the browser, not
a place of record. The user clicks “Pull GitHub changes into Overleaf”
after a send, and “Push Overleaf changes to GitHub” right after editing
there; the next pull picks it up (`O2G: <n> commits, <n> files`). Agents
never push to Overleaf.

Which types keep one:

| Type | Overleaf mirror | Why |
|----|----|----|
| manuscript (`man*`) | kept (the user’s alone) | prose is edited there |
| talk, CV | kept | slides and the CV are edited there |
| package (`cran-*`, `devel-*`) | none | code is edited locally |
| docker, lib, organize | none | nothing to compile or to write there |
| rProject | none | the template is edited locally |

A manuscript that is shared keeps its private Overleaf mirror, which
only the user sees; the co-authors edit the clean copy in the share
project. `none` in `private-overleaf.md` means the project has no
Overleaf project at all, never that it has a share repository.

Overleaf’s sync has limits that shape the private repository: it stops
above 7 MB of editable text and caps a text file at 2 MB.
`make sizecheck` reports both, and `make lint` repeats the report.
Overleaf ignores `.gitignore`, so `.gitignore` only shapes the public
export.

A project whose Overleaf project is to be removed is first confirmed in
the mirror (the same commit, private), so that a second copy exists
before the first one goes.

## The share repository

Co-authors never see the working files. They get a clean copy:

``` bash
bash .setup/scripts/share.sh <image> <stem>        # write the clean copy, commit, push
bash .setup/scripts/share.sh <image> <stem> pull   # fetch the co-authors' edits
bash .setup/scripts/share.sh <image> <stem> done   # record them as ported
```

The clean copy
([`LatexClean()`](https://ijapesigan.github.io/rProject/reference/LatexClean.md))
is the `.tex` with the tracked changes accepted, its figures, styles,
and cited references, with the PDF and the tracked PDF. The share
repository has one folder per manuscript (`<stem>/`), and its Overleaf
project is where the user and the co-authors edit. In that folder,
`pdf/` holds the clean PDF and, for a document with tracked changes, the
tracked PDF, written at every share for reading; `word/` holds the Word
copy (`share.sh ... noword` leaves it out). Neither folder is an edit to
port. Overleaf’s review comments do not reach GitHub, so co-authors
write `% NAME:` comments. Their edits come back as a diff and a
latexdiff PDF in `.setup/latex/clean/<stem>-incoming/`, and are ported
into the `.Rtex` as tracked changes.
[`Share()`](https://ijapesigan.github.io/rProject/reference/Share.md)
refuses while edits are unported.

## The public repository

The public repository is output. It is never edited, and never pushed by
hand: only the project’s `.sim/make.sh` writes to it, and only on the
user’s word. A pull request opened there is read as a suggestion and
ported into the private repository; merging it in place would be undone
by the next build.
[`vignette("releases")`](https://ijapesigan.github.io/rProject/articles/releases.md)
has the procedure.

## All private, everywhere

The private repository and the mirror are private, and so is the share
repository. `make status SET=all DRIFT=1 WRITE=1` refreshes the list of
every project’s repositories (`.setup/ai/repos.md`), with each one’s
visibility.
