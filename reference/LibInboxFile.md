# File the Approved Rows of an Inbox Table

Takes the table of
[`LibInbox()`](https://ijapesigan.github.io/rProject/reference/LibInbox.md),
as approved (and edited) by the user, and files its rows:

## Usage

``` r
LibInboxFile(path, root, plan, write = FALSE)
```

## Arguments

- path:

  Character string. The inbox folder.

- root:

  Character string. The folder with local clones of the `lib-*`
  projects.

- plan:

  Character string or data frame. The table of
  [`LibInbox()`](https://ijapesigan.github.io/rProject/reference/LibInbox.md),
  or the file it wrote.

- write:

  Logical. If `FALSE` (the default), only say what would be done.

## Value

Returns a data frame with the columns `file`, `repository`, `key`,
`status`, and `questions`, invisibly.

## Details

- `new` (with a DOI):
  [`LibAdd()`](https://ijapesigan.github.io/rProject/reference/LibAdd.md)
  writes the entry, with the row's key, and the full text is copied to
  `.setup/notes/<ext>/<repo>-<key>.<ext>`;

- `full text`: the full text is copied next to the existing entry.

All other actions are left alone. Nothing is overwritten, moved, or
removed: the inbox keeps its files. Each copy is compared with its
source. The repositories written to are formatted and checked.

## Author

Ivan Jacob Agaloos Pesigan

## Examples

``` r
if (FALSE) { # \dontrun{
LibInboxFile(path = "inbox", root = "...", plan = "inbox.tsv")
} # }
```
