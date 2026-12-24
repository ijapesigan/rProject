#!/usr/bin/env bash
# the callers read slurm_job and slurm_state
# shellcheck disable=SC2034

# Slurm: the account, and a wait that knows how the job ended. Sourced (it
# sets no shell option) by the scripts that submit a job: release-run.sh,
# build-docs.sh, build-rproject.sh, pub.sh, and rp-tmp-clean.sh. rProject only.
#
# The account is Slurm's own variable, SBATCH_ACCOUNT, which sbatch reads by
# itself. The line below is the one place that names the default; no script
# gives sbatch an account option. For one run:
#
#   SBATCH_ACCOUNT=<account> bash .setup/scripts/<script>.sh ...
#
# (the keywords take "on <account>": "build rProject on <account>").
#
#   slurm_wait <sbatch arguments>
#
# submits the job and waits for it (never pass --quiet). It returns 0 only when Slurm reports the
# job as COMPLETED: sbatch's own wait option returns 0 for a job that was
# cancelled in the queue. It sets slurm_job (the job's number) and slurm_state
# (COMPLETED, FAILED, "CANCELLED by <uid>", TIMEOUT, ..., or "not submitted").
# A job that waits SLURM_ASSOC_WAIT seconds (default 600) for a limit of the
# account (the reason starts with "Assoc", as AssocGrpBillingMinutes: the
# account has no minutes left) is cancelled, and slurm_state says so.
# SLURM_POLL is the seconds between two looks at the queue (default 30).

export SBATCH_ACCOUNT="${SBATCH_ACCOUNT:-open}"

slurm_job=""
slurm_state=""

slurm_wait() {
  local id queue state="" blocked=0 unknown=0
  local poll="${SLURM_POLL:-30}" limit="${SLURM_ASSOC_WAIT:-600}"
  slurm_job=""
  slurm_state="not submitted"
  # no --quiet among the arguments: with it sbatch prints no job number
  id="$(sbatch --parsable "$@")" || return 1
  id="${id%%;*}"
  if [[ ! "${id}" =~ ^[0-9]+$ ]]; then
    slurm_state="unknown: sbatch gave no job number (${id:-nothing})"
    return 1
  fi
  slurm_job="${id}"
  while true; do
    # an empty answer: the job left the queue, or the controller is busy
    queue="$(squeue -h -j "${id}" -o '%T %r' 2> /dev/null | head -n 1 || true)"
    if [[ -z "${queue}" ]]; then
      state="$(sacct -X -n -P -j "${id}" -o State 2> /dev/null | head -n 1 || true)"
      case "${state}" in
        "" | PENDING | RUNNING | COMPLETING | REQUEUED | RESIZING | SUSPENDED)
          unknown=$((unknown + 1))
          if [[ ${unknown} -ge 20 ]]; then
            state="UNKNOWN (neither squeue nor sacct reports job ${id})"
            break
          fi
          ;;
        *) break ;;
      esac
    else
      unknown=0
      if [[ "${queue}" == "PENDING Assoc"* ]]; then
        blocked=$((blocked + poll))
        if [[ ${blocked} -ge ${limit} ]]; then
          scancel "${id}" || true
          state="cancelled: account ${SBATCH_ACCOUNT} cannot run it"
          state+=" (${queue#PENDING }); name another account"
          break
        fi
      else
        blocked=0
      fi
    fi
    sleep "${poll}"
  done
  slurm_state="${state}"
  [[ "${state}" == "COMPLETED" ]]
}
