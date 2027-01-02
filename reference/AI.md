# Write the Project's AI Instructions

Writes the instruction files that AI tools read in this project, on top
of the global instructions installed by
[`AIGlobal()`](https://ijapesigan.github.io/rProject/reference/AIGlobal.md).

## Usage

``` r
AI(path, type = NULL)
```

## Arguments

- path:

  Character string. Project path.

- type:

  Character vector. Project types: any of `"package"`, `"cran"` (a
  package on CRAN or headed there; with `"package"`), `"manuscript"`,
  `"simulation"`, `"library"`, `"talk"`, `"cv"`, `"organize"`,
  `"grant"`, `"infra"`, `"website"`, `"container"`, and `"review"`.

## Value

Returns the paths of the files that were written, invisibly.

## Details

- `.setup/ai/project.md`: project facts that the user maintains. Created
  once and never overwritten.

- `.setup/todo/`: the user's to-do list, `todo.txt`, which agents read
  when planning and never edit, with a `.gitignore` that keeps the
  folder out of the public repository. Created only if the folder does
  not exist.

- `AGENTS.md` (Codex, Copilot CLI, Claude through `CLAUDE.md`),
  `CLAUDE.md` (Claude Code), and `.github/copilot-instructions.md`
  (Copilot in the IDE): generated, and rewritten when they change.

All of them are private (gitignored and excluded from the package
build).

The project type comes from `type`, else from an `ai` list in
`.setup/scripts/project.R` (e.g.,
`ai <- list(type = c("manuscript", "simulation"))`), else from the
template type in `.setup/scripts/project.R` (`type <- "cran"`; see
[`Template()`](https://ijapesigan.github.io/rProject/reference/Template.md)),
else it is detected: `"simulation"` if `.sim/README.md` (which describes
the simulation) exists, `"manuscript"` if a `*-manuscript*.Rtex` exists
or the name starts with `man`, `"package"` and `"cran"` for a `cran-*`
folder (its `project.R` names the package), `"library"` for `lib-*`,
`"talk"` for `talks*`, `"container"` for `docker-*`, `"website"` for
`website` and `*.github.io`, otherwise `"package"`.

Where the project lives (the private GitHub repository, the Overleaf
project, and the public GitHub repository) comes from `.setup/repo/`,
which
[`Project()`](https://ijapesigan.github.io/rProject/reference/Project.md)
creates when it is missing.

The "Make targets" table of `AGENTS.md` lists only the targets of the
project's `Makefile` (when there is none, of its type's template
`Makefile`), and its `make all` row says what `all` runs for the type.

The user chooses the Apptainer image and runs `apptainer exec`; the
instructions tell agents not to pick an image.

## Author

Ivan Jacob Agaloos Pesigan

## Examples

``` r
if (FALSE) { # \dontrun{
AI(path = getwd())
} # }
```
