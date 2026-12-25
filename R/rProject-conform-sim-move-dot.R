.ConformSimMove <- function(path,
                            template) {
  # the mover of a simulation, its Slurm job, and the split (.sim/ of a
  # "man" project with .sim/README.md) against the template's copies
  # (written once): the mover deletes blocks of cells, so a copy that
  # differs is the author's to decide. A missing one is never a row: make
  # project writes it in a simulation, and a "man" project without
  # .sim/README.md, or a project of another type, has none. A copy that
  # exists is compared whatever the project. The values of "#SBATCH --mem"
  # and "#SBATCH --time" of the job are the project's own and are not
  # compared
  files <- c("sim-move.sh", "sim-move-job.sh", "sim-split.sh")
  lines <- function(file) {
    sub(
      pattern = "^(#SBATCH --(mem|time)=).*$",
      replacement = "\\1",
      x = readLines(con = file, warn = FALSE)
    )
  }
  differs <- vapply(
    X = files,
    FUN = function(file) {
      own <- file.path(path, ".sim", file)
      source <- file.path(template$root, "once", file)
      file.exists(own) && file.exists(source) &&
        !identical(
          x = lines(file = own),
          y = lines(file = source)
        )
    },
    FUN.VALUE = logical(length = 1L)
  )
  .ConformRow(
    rule = "sim-move",
    class = "decide",
    file = file.path(".sim", files[differs]),
    message = paste(
      "differs from the template (inst/template/once/);",
      "copy the template's file, or keep a change in a script of another name"
    )
  )
}
