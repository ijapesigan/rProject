# Scan an Inbox of Full Texts for the lib-\* Library

Reads the files of an inbox folder and writes a table of what to do with
each: nothing is filed, moved, or removed.

## Usage

``` r
LibInbox(path, root, out = NULL)
```

## Arguments

- path:

  Character string. The inbox folder.

- root:

  Character string. The folder with local clones of the `lib-*`
  projects.

- out:

  Character string or `NULL`. The tab-separated file to write. If
  `NULL`, `tmp/YYYY-MM-DD-lib-inbox.tsv` under `root`.

## Value

Returns a data frame with the columns `file`, `identifier`, `action`,
`repository`, `key`, and `questions`, invisibly.

## Details

- PDF, EPUB, and DjVu: the DOI, arXiv id, or ISBN in the first pages
  (`pdftotext`, `djvutxt`, or the EPUB's metadata);

- `.bib` and `.ris`: each record and its DOI;

- matched against every filed full text by its bytes, then against every
  `lib-*` entry by DOI and title.

A file is called a duplicate only when its bytes are filed, or when both
the DOI and the title of an entry are in it; a lone DOI or title may be
that of a cited work, so it is asked about.

The actions are `new` (an entry to add), `full text` (the entry exists
without one), `duplicate`, `skip` (an EPUB or a record next to its PDF),
and `ask` (what only the user can decide, such as a preprint, a file
with no identifier, or a key already in use). The files come from the
web: they are read as data, never run. Only DOIs and arXiv ids are sent
out (to Crossref, DataCite, and PubMed).

## Author

Ivan Jacob Agaloos Pesigan

## Examples

``` r
if (FALSE) { # \dontrun{
LibInbox(path = "inbox", root = "...")
} # }
```
