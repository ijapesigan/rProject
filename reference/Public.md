# Check the Public Export

Checks the working tree that `make auto` is about to publish (after
`clone.sh` swaps in the public `.git`): `origin` is the repository in
`.setup/repo/public-github.md`, no private files (e.g., `.setup/ai/`,
`.setup/logs/`, `AGENTS.md`), no file larger than 50 MB, no tokens
([`SecretScan()`](https://ijapesigan.github.io/rProject/reference/SecretScan.md))
in the files that would be published, and no workflow of the public
repository that the push would delete. `make auto` calls `Public()`
before `git add`, so a failed check stops the push.

## Usage

``` r
Public(path)
```

## Arguments

- path:

  Character string. Project path.

## Value

Returns the files that would be published, invisibly.

## Author

Ivan Jacob Agaloos Pesigan

## Examples

``` r
if (FALSE) { # \dontrun{
Public(path = getwd())
} # }
```
