
## Simulation

- Scripts are in `.sim/`; read `.sim/README.md` first, and follow
  `.setup/ai/style/simulation.md` (seeds, failures, output, SLURM).
- Jobs run inside the image (`apptainer exec -B ~/work:$(readlink -f ~/work) -B /scratch/ibp5092`): by default a SLURM job array of
  blocks; older simulations may use GNU Parallel on a whole node. The user
  submits jobs on the compute nodes or the local nodes; you never submit a job.
- Before handing over a job: a smoke test with one or two replications on the
  submit node, inside the image, and `sbatch --test-only` on the job script
  (it checks the script and submits nothing). A job script names no account:
  `sbatch` reads `SBATCH_ACCOUNT`.
- Output: cells are written to the fast tier (`SIM_OUTPUT`), never to the project. With `SIM_ARCHIVE` set, a finished
  block (the file `DONE`) is packed by `.sim/sim-move.sh` into one `.tar.gz` and a checksum list in the archive, by one
  Slurm job after the array (`sbatch --dependency=afterany:<array job> sim-move-job.sh`); resume reads the lists. The
  archive is a staging place: `.sim/sim-split.sh` cuts a `.tar.gz` over 2 GB into parts before an upload. A study that
  is not for a paper keeps its summaries only, and its README says so.
- You never delete a block, a cell, or an archived file, never run the mover on real output, and never edit
  `sim-move.sh`, `sim-move-job.sh`, or `sim-split.sh` (the template's, written once
  into `.sim/` since the project has `.sim/README.md`; `Conform()` flags a copy that differs).
- Summaries must be compressed and under 50 MB, and must not repeat raw output.
  Run `make sizecheck` before uploading.
- When a run fails, read the SLURM output and the error files, and list the
  failed tasks and replications with the first error of each.
