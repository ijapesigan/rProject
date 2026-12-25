# Check the Public Export

Checks the working tree that `make auto` is about to publish (after
`clone.sh` swaps in the public `.git`): `origin` is the repository in
`.setup/repo/public-github.md`, no private files (e.g., `.setup/ai/`,
`.setup/logs/`, `AGENTS.md`), no file larger than 50 MB, no tokens
([`SecretScan()`](https://ijapesigan.github.io/rProject/reference/SecretScan.md))
in the files that would be published, no workflow of the public
repository that the push would delete, and no public script in
`.setup/data-analysis/` or `.setup/data-process/` that names a script
the `.gitignore` holds back (the public CI sources every public script).
`make auto` calls `Public()` before `git add`, so a failed check stops
the push.

## Usage

``` r
Public(path)
```

## Arguments

- path:

  Character string. Project path.

## Value

Returns the files that would be published, invisibly.

## Details

Git applies `.gitignore` to untracked files only, so a file that was
public once would stay public after the project ignores it. `Public()`
takes every tracked file that the project's `.gitignore` files ignore
out of the index of the public clone (the working file stays, and so do
the older public commits), and names each one; `git add --all` then
commits the removal.

## Author

Ivan Jacob Agaloos Pesigan

## Examples

``` r
if (FALSE) { # \dontrun{
Public(path = getwd())
} # }
```
