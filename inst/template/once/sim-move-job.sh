#!/usr/bin/env bash
#SBATCH --job-name=sim-move
#SBATCH --nodes=1
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=1
#SBATCH --mem=1G
#SBATCH --time=04:00:00
#SBATCH --mail-type=END,FAIL
#SBATCH --output=sim-move-%j.out
#SBATCH --error=sim-move-%j.err
# The Slurm job of the mover: runs sim-move.sh once, after the job array.
# Usage, from .sim/:
#   SIM_ARCHIVE=<folder> sbatch --dependency=afterany:<array job> \
#     sim-move-job.sh
###############################################################################
# Written once by rProject::Template() (inst/template/once/sim-move-job.sh),
# in .sim/ of a "man" project; Conform() flags a copy that differs (rule
# sim-move). The values of "#SBATCH --mem" and "#SBATCH --time" above are
# the project's own (Conform() ignores them). The file names no account:
# sbatch reads SBATCH_ACCOUNT.
#
# One job, one CPU, after the array only (afterany: it also runs when
# elements failed, and moves the blocks that finished). The blocks are
# packed on the node's local disk (TMPDIR).
#
# Settings (environment variables, read by sbatch when the job is
# submitted):
#   SIM_ARCHIVE  the archive (required), for example
#                /scratch/$USER/archive/sim
#   SIM_OUTPUT   the fast tier (default: /scratch/$USER/sim-output/<project>,
#                as in sim-args.R)
# The other settings are those of sim-move.sh.
###############################################################################

set -Eeuo pipefail

sim="${SLURM_SUBMIT_DIR:-${PWD}}"
if [[ ! -f "${sim}/sim-move.sh" && -f "${sim}/.sim/sim-move.sh" ]]; then
  sim="${sim}/.sim"
fi
if [[ ! -f "${sim}/sim-move.sh" ]]; then
  echo "sim-move-job: STOPPED: submit from .sim/ (no sim-move.sh in ${sim})"
  exit 1
fi
sim="$(readlink -f "${sim}")"
project="$(basename "$(dirname "${sim}")")"
if [[ -z "${SIM_ARCHIVE:-}" ]]; then
  echo "sim-move-job: STOPPED: SIM_ARCHIVE is not set"
  exit 1
fi
export SIM_ARCHIVE
export SIM_OUTPUT="${SIM_OUTPUT:-/scratch/${USER}/sim-output/${project}}"
export SIM_PROJECT="${SIM_PROJECT:-${project}}"
bash "${sim}/sim-move.sh"
