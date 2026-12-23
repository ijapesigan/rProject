.PHONY: project upgrade template tree review reviewindex secretscan ai clean all clone release auto send share verify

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

# project AI instructions: AGENTS.md, CLAUDE.md, .github/copilot-instructions.md
ai:
	@echo "\n\nWriting the project's AI instructions...\n\n"
	@Rscript -e "rProject::AI(\"${PWD}\")"

# make review: compiles the reports (.setup/latex/*.tex) into .setup/latex/pdf/;
# nothing reads confidential/
review:
	@echo "\n\nCompiling the reports...\n\n"
	@set -e; for f in .setup/latex/*.tex; do \
	latexmk -pdf -norc -interaction=nonstopmode -halt-on-error -output-directory=.setup/latex/pdf "$$f"; \
	done

# make reviewindex: the reviews of the work folder in <work>/Review-index.md
reviewindex:
	@echo "\n\nListing the reviews...\n\n"
	@Rscript -e "rProject::ReviewIndex(dirname(\"${PWD}\"))"

secretscan:
	@echo "\n\nScanning for secrets...\n\n"
	@Rscript -e "rProject::SecretScan(\"${PWD}\")"

clean:
	@rm -rf .setup/latex/pdf

all: project review reviewindex

# a review is confidential and stays on this machine: no git, no GitHub
clone release auto send share verify:
	@echo "\n\nA review project is local only: nothing is pushed, shared, or published.\n\n"
	@exit 1
