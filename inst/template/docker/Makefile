.PHONY: all release build clean cleanall cleanpkg cleanproj cleanpush clone readme docs dotfiles aiglobal agents secretscan verify status spec log fixup send share sharepull sizecheck public ai lint local localforce pkg project push style template tree conform upgrade auto

# the Make Project workflow runs make clean, then make push
push: build docs cleanpush

project:
	@echo "\n\nBuilding project...\n\n"
	@# a project without make-project.R gets the current one from rProject on
	@# GitHub (it installs the newest rProject first), so an older rProject in
	@# the image cannot stop the build; Template() of the image only offline
	@test -f .setup/scripts/make-project.R || Rscript -e "download.file(\"https://raw.githubusercontent.com/ijapesigan/rProject/main/inst/template/common/dot-setup/scripts/make-project.R\", \".setup/scripts/make-project.R\", quiet = TRUE)" || Rscript -e "rProject::Template(\"${PWD}\")"
	@Rscript .setup/scripts/make-project.R ${PWD} ${LOCK}

upgrade:
	@echo "\n\nUpgrading rProject (the next make auto updates the lock)...\n\n"
	@# a project without make-project.R gets the current one from rProject on
	@# GitHub (it installs the newest rProject first), so an older rProject in
	@# the image cannot stop the build; Template() of the image only offline
	@test -f .setup/scripts/make-project.R || Rscript -e "download.file(\"https://raw.githubusercontent.com/ijapesigan/rProject/main/inst/template/common/dot-setup/scripts/make-project.R\", \".setup/scripts/make-project.R\", quiet = TRUE)" || Rscript -e "rProject::Template(\"${PWD}\")"
	@Rscript .setup/scripts/make-project.R ${PWD} UPGRADE

template:
	@echo "\n\nWriting template files...\n\n"
	@Rscript -e "rProject::Template(\"${PWD}\")"

tree:
	@Rscript -e "rProject::Tree(\"${PWD}\")"

# make conform [REFERENCE=<project>] [REMOTE=TRUE] [LINT=TRUE] [TESTS=TRUE] [FIX=TRUE [TOPIC=<topic>]]
# compares the project with the standard; FIX=TRUE writes the missing files
# and removes the strays (main.tex), then updates the log (send.sh sends it);
# LINT=TRUE runs make lint and TESTS=TRUE runs the unit tests (findings, logs in tempdir)
conform:
	@echo "\n\nChecking the project against the standard...\n\n"
	@if [ "$(FIX)" = "TRUE" ]; then \
	Rscript -e "rProject::ConformFix(\"${PWD}\", reference = if (nzchar(\"$(REFERENCE)\")) \"$(REFERENCE)\", topic = \"$(or ${TOPIC},conform)\", remove = TRUE, lint = $(if $(filter TRUE,${LINT}),TRUE,FALSE), tests = $(if $(filter TRUE,${TESTS}),TRUE,FALSE))"; \
	else \
	Rscript -e "rProject::Conform(\"${PWD}\", reference = if (nzchar(\"$(REFERENCE)\")) \"$(REFERENCE)\", remote = $(if $(filter TRUE,${REMOTE}),TRUE,FALSE), lint = $(if $(filter TRUE,${LINT}),TRUE,FALSE), tests = $(if $(filter TRUE,${TESTS}),TRUE,FALSE))"; \
	fi

pkg:
	@echo "\n\nInstalling packages...\n\n"
	@Rscript .setup/scripts/make-packages.R ${PWD}

dotfiles:
	@echo "\n\nBuilding dotfiles...\n\n"
	@Rscript .setup/scripts/make-config.R ${PWD}

aiglobal:
	@echo "\n\nInstalling global AI instructions...\n\n"
	@Rscript -e "rProject::AIGlobal(\"${PWD}\")"

clean:
	@echo "\n\nCleaning...\n\n"
	@Rscript -e "rProject::Clean(\"${PWD}\")"
	@rm -rf "${PWD}/TEMPDIR.*"

cleanpush:
	@echo "\n\nCleaning in prep for push...\n\n"
	@Rscript -e "rProject::Clean(\"${PWD}\", push = TRUE)"

cleanpkg:
	@echo "\n\nCleaning packages...\n\n"
	@Rscript -e "rProject::CleanPkg(\"${PWD}\")"

cleanproj:
	@echo "\n\nCleaning project...\n\n"
	@Rscript -e "rProject::CleanProj(\"${PWD}\")"

style:
	@echo "\n\nStyling...\n\n"
	@Rscript -e "rProject::Style(\"${PWD}\")"

lint: style
	@echo "\n\nLinting...\n\n"
	@Rscript -e "rProject::Lint(\"${PWD}\")"
	@Rscript -e "if (exists('SizeCheck', envir = asNamespace('rProject'))) rProject::SizeCheck(\"${PWD}\")"

# the agents' command line tools, on the host (no R, no Apptainer): installs
# the missing ones (in ~/work/tools, linked, where ~/work exists); UPDATE=TRUE updates them
agents:
	@bash .setup/scripts/agents.sh $(if $(UPDATE),--update,)

sizecheck:
	@echo "\n\nChecking Overleaf limits...\n\n"
	@Rscript -e "rProject::SizeCheck(\"${PWD}\", error = TRUE)"

# after make clone: checks what make auto would publish
public:
	@echo "\n\nChecking the public export...\n\n"
	@Rscript -e "rProject::Public(\"${PWD}\")"

secretscan:
	@echo "\n\nScanning for secrets...\n\n"
	@Rscript -e "rProject::SecretScan(\"${PWD}\")"

# apptainer exec -B ~/work:$(readlink -f ~/work) <sif> make verify RECORD=TRUE (on Roar, add -B /scratch/ibp5092)
# pulls the private repository into .verify (where SSH works in the
# container), then checks the push; on Roar, first run on the host:
# bash .setup/scripts/verify.sh
verify:
	@echo "\n\nVerifying the Overleaf push...\n\n"
	@bash .setup/scripts/verify.sh || echo "\n\nWARNING: .verify was not updated (no SSH here). Run bash .setup/scripts/verify.sh on the host, then make verify again.\n\n"
	@Rscript -e "rProject::Verify(\"${PWD}\", record = $(if $(filter TRUE,${RECORD}),TRUE,FALSE))"

# make status SET=<type>|all PROJECTS="a b" DRIFT=1 WRITE=1 (host; gh)
status:
	@echo "\n\nReporting the private and public repositories...\n\n"
	@SET="$(SET)" DRIFT="$(DRIFT)" WRITE="$(WRITE)" bash .setup/scripts/repo-status.sh $(PROJECTS)

# make spec TOPIC=<topic>
spec:
	@echo "\n\nCreating a spec...\n\n"
	@Rscript -e "rProject::Spec(\"${PWD}\", topic = \"${TOPIC}\")"

# make log TOPIC=<topic> SUMMARY="<first line of the commit message>"
# make log TOPIC=<topic> UPDATE=TRUE refreshes the file lists
log:
	@echo "\n\nWriting the change-set log...\n\n"
	@Rscript -e "rProject::Log(\"${PWD}\", topic = \"${TOPIC}\", summary = \"${SUMMARY}\", update = $(if $(filter TRUE,${UPDATE}),TRUE,FALSE))"

# make fixup TOPIC=<topic> SUMMARY="<first line of the fix-up's commit message>"
# adds a fix-up section, a pending Pushes row, and a pending index row to the topic's log
fixup:
	@echo "\n\nAdding a fix-up to the change-set log...\n\n"
	@Rscript -e "rProject::FixUp(\"${PWD}\", topic = \"${TOPIC}\", summary = \"${SUMMARY}\")"

# make send TOPIC=<topic> [FIXUP=TRUE] commits the log's files to the private
# repository clone (.verify); bash .setup/scripts/send.sh pushes (on the host)
send:
	@echo "\n\nCommitting the change set to .verify...\n\n"
	@Rscript -e "rProject::Send(\"${PWD}\", topic = \"${TOPIC}\", fixup = $(if $(filter TRUE,${FIXUP}),TRUE,FALSE))"

# make share FILE=<stem> puts the clean copy in the share clone
# (<work>/share/<project>); bash .setup/scripts/share.sh pushes (on the host)
share:
	@echo "\n\nSharing the clean copy...\n\n"
	@Rscript -e "rProject::Share(\"${PWD}\", file = \"$(FILE)\")"

# make sharepull FILE=<stem> [DONE=TRUE] writes the co-authors' edits to
# .setup/latex/clean/<stem>-incoming/; DONE=TRUE records them as ported
sharepull:
	@echo "\n\nReading the share repository...\n\n"
	@Rscript -e "rProject::SharePull(\"${PWD}\", file = \"$(FILE)\", done = $(if $(filter TRUE,${DONE}),TRUE,FALSE))"

# project AI instructions: AGENTS.md, CLAUDE.md, .github/copilot-instructions.md
ai:
	@echo "\n\nWriting the project's AI instructions...\n\n"
	@Rscript -e "rProject::AI(\"${PWD}\")"

# an image is not an R package: no vignettes, data, or tarball to build
build: project pkg lint

readme:
	@echo "\n\nBuilding README.md...\n\n"
	@Rscript -e "rProject::ReadMe(\"${PWD}\")"

# README.md only: an image has no manual and no CITATION.cff
docs: readme

# an image has no LaTeX, pkgdown, quarto, or coverage
all: project lint build docs

cleanall: clean cleanpush cleanpkg

local: project dotfiles
	@echo "\n\nInstalling local applications...\n\n"
	@Rscript -e "rProject::InstallLocal(all = TRUE)"
	@Rscript .setup/scripts/make-config.R ${PWD}

localforce: project dotfiles
	@echo "\n\nInstalling local applications...\n\n"
	@Rscript -e "rProject::InstallLocal(all = TRUE, force = TRUE)"
	@Rscript .setup/scripts/make-config.R ${PWD}

clone: project
	@bash .setup/scripts/clone.sh

# make all, the secret scan, then make auto (commit, push, tag); it stops at the
# first failure. Then look at the runs: gh run list -R <public repository>
release: all secretscan auto
	@echo "\n\nReleased. Check that Make Project started on the pushed commit.\n\n"

auto: clone
	@Rscript -e "if (exists('Public', envir = asNamespace('rProject'))) rProject::Public(\"${PWD}\") else message('\n\nWARNING: rProject is older than 0.0.33; the public export was NOT checked. Run make project.\n\n')"
	@Rscript -e "if (exists('Lock', envir = asNamespace('rProject'))) rProject::Lock(\"${PWD}\")"
	@git add --all
	@git commit -m "Automated build."
	@git push origin main
	@V=$$(sed -n 's/^Version: *//p' DESCRIPTION 2> /dev/null); \
	if [ -n "$$V" ] && ! git rev-parse -q --verify "refs/tags/v$$V" > /dev/null; then \
		git tag -a "v$$V" -m "v$$V" && git push origin "v$$V"; \
	fi
