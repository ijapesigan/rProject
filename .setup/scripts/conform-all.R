# rProject::Conform() over every typed project of a folder, read-only, several
# at a time. rp-conform-all.sh runs it inside the container.
# Usage: Rscript conform-all.R <work> <out.tsv> <cores> <library>
#   work     the folder of the projects
#   out.tsv  the rows (project, class, rule, file, message), sorted; classes
#            fix, decide, and error (a project Conform() could not read)
#   cores    the number of projects checked at the same time
#   library  the library that holds rProject (rProject's own .library)
# Prints the rProject version and the number of projects.

args <- commandArgs(trailingOnly = TRUE)
work <- normalizePath(path = args[1])
out <- args[2]
cores <- as.integer(x = args[3])
.libPaths(new = c(args[4], .libPaths()))

ConformOne <- function(d) {
  project <- basename(path = d)
  rows <- tryCatch(
    expr = suppressMessages(
      expr = rProject::Conform(path = d)
    ),
    error = function(e) {
      conditionMessage(c = e)
    }
  )
  if (!is.data.frame(x = rows)) {
    rows <- data.frame(
      class = "error",
      rule = "conform-error",
      file = "-",
      message = rows
    )
  }
  rows <- rows[
    rows$class %in% c("fix", "decide", "error"),
    c("class", "rule", "file", "message"),
    drop = FALSE
  ]
  if (nrow(x = rows) == 0L) {
    NULL
  } else {
    cbind(project = project, rows)
  }
}

dirs <- list.dirs(path = work, recursive = FALSE)
dirs <- dirs[
  file.exists(file.path(dirs, ".setup", "scripts", "project.R"))
]
rows <- parallel::mclapply(
  X = dirs,
  FUN = ConformOne,
  mc.cores = cores,
  mc.preschedule = FALSE
)
failed <- !vapply(
  X = rows,
  FUN = function(x) {
    is.null(x = x) || is.data.frame(x = x)
  },
  FUN.VALUE = logical(length = 1)
)
if (any(failed)) {
  stop(
    "conform-all.R: no result for ",
    paste(basename(path = dirs[failed]), collapse = ", ")
  )
}
rows <- do.call(what = rbind, args = rows)
if (is.null(x = rows)) {
  rows <- data.frame(
    project = character(length = 0),
    class = character(length = 0),
    rule = character(length = 0),
    file = character(length = 0),
    message = character(length = 0)
  )
}
# one row per line: a message may hold tabs and line breaks
for (column in names(x = rows)) {
  rows[[column]] <- trimws(
    x = gsub(
      pattern = "[[:space:]]+",
      replacement = " ",
      x = as.character(x = rows[[column]])
    )
  )
}
lines <- sort(
  x = unique(
    x = do.call(
      what = paste,
      args = c(unname(obj = as.list(x = rows)), sep = "\t")
    )
  ),
  method = "radix"
)
writeLines(text = lines, con = out)
cat(
  "rProject ",
  as.character(x = utils::packageVersion(pkg = "rProject")),
  "\n",
  "projects ",
  length(x = dirs),
  "\n",
  sep = ""
)
