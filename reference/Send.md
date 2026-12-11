# Commit a Change Set to the Private Repository (`make send`)

Copies the files that the change-set log lists as new or edited into the
clone of the private repository (`.verify`), at their paths in the
project, removes the files the log lists as deleted, and commits with
the log's commit message. The files are those of
[`Upload()`](https://ijapesigan.github.io/rProject/reference/Upload.md):
generated files and the template files that make writes are left out.

## Usage

``` r
Send(path, topic, fixup = FALSE, private = file.path(path, ".verify"))
```

## Arguments

- path:

  Character string. Project path.

- topic:

  Character string. Short topic in kebab case (e.g., `"log-spec"`). The
  change-set log uses the same topic.

- fixup:

  Logical. If `TRUE`, use the lists of the newest fix-up section of the
  log and name the folder `...-fixup`. Otherwise, use the lists of the
  change set itself.

- private:

  Character string. Path to the clone of the private repository.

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
committed, or commits that are not pushed.

## Author

Ivan Jacob Agaloos Pesigan

## Examples

``` r
if (FALSE) { # \dontrun{
Send(path = getwd(), topic = "my-topic")
} # }
```
