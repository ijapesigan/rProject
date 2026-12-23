# Commit a Change Set to the Private Repository (`make send`)

Copies the files that the change-set log lists as new or edited into the
clone of the private repository (`.verify`), at their paths in the
project, removes the files the log lists as deleted, and commits with
the log's commit message. Generated files and the template files that
make writes are left out.

## Usage

``` r
Send(
  path,
  topic,
  fixup = FALSE,
  private = file.path(path, ".verify"),
  base = NULL
)
```

## Arguments

- path:

  Character string. Project path.

- topic:

  Character string. Short topic in kebab case (e.g., `"log-spec"`). The
  change-set log uses the same topic.

- fixup:

  Logical. If `TRUE`, use the lists and the commit message of the newest
  fix-up section of the log
  ([`FixUp()`](https://ijapesigan.github.io/rProject/reference/FixUp.md)).
  Otherwise, use those of the change set itself.

- private:

  Character string. Path to the clone of the private repository.

- base:

  Character string. The commit since which the user's pushes are looked
  for. If `NULL`, the commit before the session's first pull, which
  `.setup/scripts/verify.sh` keeps in
  `<work>/tmp/verify/<project>.base`.

## Value

Returns the SHA of the new commit invisibly (`NA` when nothing changed).

## Details

`Send()` does not push: SSH keys may not be visible in the container.
`.setup/scripts/send.sh`, on the host, pulls `.verify` first, runs
`make send`, pushes, and runs `make verify RECORD=TRUE`. Before it
copies anything, `Send()` runs
[`SecretScan()`](https://ijapesigan.github.io/rProject/reference/SecretScan.md)
on the listed files and stops if one holds a token or is a secret file
by its name. `Send()` refuses when `.verify` has changes that are not
committed, or commits that are not pushed. A send may overwrite: for
each listed file that the user changed in the private repository since
`base` (a commit that is not a send, for example a push from Overleaf)
and that the send replaces with a different version, `Send()` prints one
line, `overwrites: <file> (<commit> <subject>)`. History is the way
back.

## Author

Ivan Jacob Agaloos Pesigan

## Examples

``` r
if (FALSE) { # \dontrun{
Send(path = getwd(), topic = "my-topic")
} # }
```
