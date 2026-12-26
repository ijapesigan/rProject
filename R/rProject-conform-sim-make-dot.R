.ConformSimMake <- function(path,
                            template) {
  # .sim/make.sh against the template's copy (written once, then the
  # project's): a copy that differs is the author's to decide; a missing one
  # is written by make project. The values of "#SBATCH --mem",
  # "#SBATCH --time", and "CLEAN_DATA_FILES=" are the project's own and are
  # not compared
  own <- file.path(path, ".sim", "make.sh")
  source <- file.path(template$root, "once", "sim-make.sh")
  lines <- function(file) {
    sub(
      pattern = "^(#SBATCH --(mem|time)=|CLEAN_DATA_FILES=).*$",
      replacement = "\\1",
      x = readLines(con = file, warn = FALSE)
    )
  }
  differs <- file.exists(own) && file.exists(source) &&
    !identical(
      x = lines(file = own),
      y = lines(file = source)
    )
  .ConformRow(
    rule = "sim-make",
    class = "decide",
    file = if (differs) {
      file.path(".sim", "make.sh")
    } else {
      character(length = 0L)
    },
    message = paste(
      "differs from the template (inst/template/once/sim-make.sh);",
      "chained jobs go in .sim/make-<name>.sh"
    )
  )
}
