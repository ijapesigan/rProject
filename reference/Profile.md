# Setup `.Rprofile`

Writes `.Rprofile` for every project, with or without a `DESCRIPTION`,
so that `.library` comes first in
[`.libPaths()`](https://rdrr.io/r/base/libPaths.html) and `make` runs
the project's rProject, not the one in the image.

## Usage

``` r
Profile(path, project)
```

## Arguments

- path:

  Character string. Project path.

- project:

  Character string. Project name.

## Value

Called for its side effects; the value is not meaningful.

## Author

Ivan Jacob Agaloos Pesigan

## Examples

``` r
if (FALSE) { # \dontrun{
Profile(path = getwd(), project = "myProject")
} # }
```
