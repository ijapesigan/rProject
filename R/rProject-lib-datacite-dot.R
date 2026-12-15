.LibDatacite <- function(doi) {
  # the DataCite record of a DOI (arXiv's registry), in the layout of a
  # Crossref record so that .LibEntry() reads it, or NULL
  url <- paste0(
    "https://api.datacite.org/dois/",
    utils::URLencode(URL = doi, reserved = FALSE)
  )
  record <- tryCatch(
    expr = jsonlite::fromJSON(txt = url, simplifyVector = FALSE),
    error = function(e) {
      NULL
    }
  )
  attributes <- record$data$attributes
  if (is.null(x = attributes)) {
    NULL
  } else {
    abstracts <- Filter(
      f = function(d) {
        identical(x = d$descriptionType, y = "Abstract")
      },
      x = attributes$descriptions
    )
    list(
      type = "posted-content",
      DOI = attributes$doi,
      title = list(attributes$titles[[1]]$title),
      author = lapply(
        X = attributes$creators,
        FUN = function(p) {
          if (is.null(x = p$familyName)) {
            list(name = p$name)
          } else {
            list(given = p$givenName, family = p$familyName)
          }
        }
      ),
      issued = list(
        `date-parts` = list(list(attributes$publicationYear))
      ),
      abstract = if (length(x = abstracts) > 0L) {
        abstracts[[1]]$description
      },
      publisher = "arXiv"
    )
  }
}
