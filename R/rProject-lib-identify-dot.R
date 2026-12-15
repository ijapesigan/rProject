.LibIdentify <- function(file) {
  # the DOI, arXiv id, or ISBN in the first pages of a full text (or in an
  # arXiv file name): list(doi, arxiv, isbn, other, text); other = further
  # DOIs found, which may belong to cited works
  text <- .LibText(file = file)
  all_matches <- function(pattern, x) {
    unlist(
      x = regmatches(
        x = x,
        m = gregexpr(pattern = pattern, text = x, perl = TRUE)
      )
    )
  }
  dois <- all_matches(
    pattern = "10\\.[0-9]{4,9}/[-._;()/:A-Za-z0-9<>]+",
    x = text
  )
  # trailing punctuation, and a closing bracket with no opening one
  dois <- sub(pattern = "[.;:,]+$", replacement = "", x = dois)
  count <- function(pattern) {
    rest <- gsub(pattern = pattern, replacement = "", x = dois)
    nchar(x = dois) - nchar(x = rest)
  }
  unmatched <- grepl(pattern = "\\)$", x = dois) &
    count(pattern = "[)]") > count(pattern = "[(]")
  dois[unmatched] <- sub(
    pattern = "\\)$",
    replacement = "",
    x = dois[unmatched]
  )
  # a DOI in angle brackets: <10.1000/x>
  unmatched <- grepl(pattern = ">$", x = dois) &
    count(pattern = ">") > count(pattern = "<")
  dois[unmatched] <- sub(pattern = ">$", replacement = "", x = dois[unmatched])
  dois <- dois[!duplicated(x = tolower(x = dois))]
  base <- basename(path = file)
  arxiv <- all_matches(
    pattern = paste0(
      "(?i)arXiv:[[:space:]]*\\K",
      "([0-9]{4}\\.[0-9]{4,5}|[a-z-]+/[0-9]{7})"
    ),
    x = text
  )
  from_name <- all_matches(
    pattern = "^[0-9]{4}\\.[0-9]{4,5}(?=(v[0-9]+)?\\.[A-Za-z]+$)",
    x = base
  )
  arxiv <- c(from_name, arxiv)[1]
  isbns <- all_matches(
    pattern = paste0(
      "ISBN(?:-1[03])?(?:[[:space:]]*\\([^)]*\\))?",
      "[[:space:]:]*\\K[0-9][-0-9 ]{8,15}[0-9Xx]"
    ),
    x = text
  )
  isbns <- toupper(x = gsub(pattern = "[- ]", replacement = "", x = isbns))
  # only ISBNs whose check digit is right
  valid <- vapply(
    X = isbns,
    FUN = function(isbn) {
      digits <- strsplit(x = isbn, split = "")[[1]]
      values <- suppressWarnings(expr = as.integer(x = digits))
      values[digits == "X"] <- 10L
      if (length(x = values) == 13L) {
        weights <- rep_len(x = c(1L, 3L), length.out = 13L)
        isTRUE(x = sum(values * weights) %% 10L == 0L)
      } else if (length(x = values) == 10L) {
        isTRUE(x = sum(values * 10:1) %% 11L == 0L)
      } else {
        FALSE
      }
    },
    FUN.VALUE = logical(length = 1)
  )
  list(
    doi = dois[1],
    arxiv = arxiv,
    isbn = unname(obj = isbns[valid][1]),
    other = dois[-1],
    text = text
  )
}
