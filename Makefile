# Every command for this project. Run make from Git Bash on Windows, or from
# any POSIX shell on macOS/Linux. Compatible with GNU Make 3.81.
# MATLAB runs on the host: the one you installed (see README.md).

.DEFAULT_GOAL := help

# Optional plain KEY=value lines from .env (MATLAB, ISETCAM_DIR, ISETFISE_DIR).
-include .env
export

# The MATLAB executable; set MATLAB in .env when it is not on the PATH.
MATLAB ?= matlab

# ISETCam, pinned by commit. Changing the pin is a commit of its own.
ISETCAM_URL    := https://github.com/ISET/isetcam.git
ISETCAM_COMMIT := 111564fae7cd47745a2202ffa267812f8827a729
ISETCAM_PATH   := $(if $(ISETCAM_DIR),$(ISETCAM_DIR),deps/isetcam)

# Batch MATLAB keeps its preferences inside the repository, never in yours.
BATCH := MATLAB_PREFDIR="$(CURDIR)/.matlab_prefs" "$(MATLAB)" -batch
# Batch MATLAB started in matlab/ with ISETCam and this code on the path.
IN_MATLAB = $(BATCH) "cd('$(CURDIR)/matlab'); startup_pinhole; $(1)"

TEST_NAME ?=
# Pinhole shape for make figures: a built-in name (SHAPE=slit-vertical) or a
# black-and-white image (SHAPE_FILE=shapes/my-shape.png). Default: the circle.
SHAPE ?=
SHAPE_FILE ?=

.PHONY: help app verify clean test test-gui lint figures nautilus shape-check shape-template screenshots reference push deps matlab-check

##@ Everyday

help: ## List the targets
	@awk 'BEGIN {FS = ":.*## "} \
	  /^##@/ {printf "\n%s\n", substr($$0, 5)} \
	  /^[a-z-]+:.*## / {printf "  make %-14s %s\n", $$1, $$2}' $(MAKEFILE_LIST)
	@echo

app: ## Open MATLAB with the Pinhole Explorer
	"$(MATLAB)" -sd "$(CURDIR)/matlab" -r "pinholeExplorer"
	@echo "MATLAB is starting; the Pinhole Explorer opens when it is ready."

verify: lint test ## Check that it all works: lint, then the tests
	@echo "verify: all checks passed."

clean: ## Remove generated files (keeps .env and deps/)
	rm -rf .matlab_prefs .test_tmp
	rm -f results/sweep*.mat

##@ While developing

test: ## Run the MATLAB tests except GUI ones (TEST_NAME='test_pinhole/*Airy*' filters)
	$(call IN_MATLAB,runPinholeTests('$(TEST_NAME)');)

test-gui: ## Run the tests that click real controls (needs a visible desktop)
	$(call IN_MATLAB,runPinholeTests('$(TEST_NAME)', GUI=true);)

lint: ## Report MATLAB code issues in matlab/ and validation/, changing nothing
	$(call IN_MATLAB,runPinholeLint({'matlab','validation'}))

figures: ## Rerun the analysis scripts (SHAPE=name or SHAPE_FILE=file for another shape; ~10 min)
	PINHOLE_SHAPE="$(SHAPE)" PINHOLE_SHAPE_FILE="$(SHAPE_FILE)" \
	  $(call IN_MATLAB,s_pinholeTheory; s_pinholeSweep; s_pinholeRender; s_nautilus)

nautilus: ## Rerun the Nautilus photon-noise analysis: figures/nautilus-*.png and printed checks (~2 min)
	$(call IN_MATLAB,s_nautilus)

shape-check: ## Check a shape image against the rules (SHAPE_FILE=shapes/my-shape.png)
	@if [ -z "$(SHAPE_FILE)" ]; then echo "Give the file: make shape-check SHAPE_FILE=shapes/my-shape.png"; exit 1; fi
	$(call IN_MATLAB,pinholeShapeCheck('$(SHAPE_FILE)');)

shape-template: ## Write shapes/template.png, a blank shape to draw on, and an example
	$(call IN_MATLAB,pinholeShapeTemplate('$(CURDIR)/shapes');)

screenshots: ## Save a picture of each Explorer tab in figures/explorer-*.png (opens a window)
	$(call IN_MATLAB,s_explorerScreenshots)

reference: ## Run the independent reference checks (validation/, base MATLAB only)
	$(BATCH) "cd('$(CURDIR)/validation'); restoredefaultpath; run_independent_checks"

push: ## Push the current feature branch to origin (refuses main; sets no upstream)
	@branch=$$(git branch --show-current); \
	if [ -z "$$branch" ] || [ "$$branch" = "main" ]; then \
	  echo "Refusing to push '$${branch:-a detached HEAD}': main changes only through a pull request."; exit 1; \
	fi; \
	echo "Pushing $$branch to origin ..."; \
	git push origin "$$branch"

##@ Only when setting up or changing dependencies

deps: ## Fetch ISETCam at the pinned commit into deps/isetcam (or check it)
	@if [ -n "$(ISETCAM_DIR)" ]; then \
	  echo "ISETCAM_DIR is set ($(ISETCAM_DIR)); nothing to fetch. 'make matlab-check' checks it."; \
	elif [ -e deps/isetcam ]; then \
	  have=$$(git -C deps/isetcam rev-parse HEAD 2>/dev/null); \
	  if [ "$$have" = "$(ISETCAM_COMMIT)" ]; then \
	    echo "deps/isetcam is at the pinned commit $(ISETCAM_COMMIT)."; \
	  else \
	    echo "deps/isetcam is not at the pinned commit $(ISETCAM_COMMIT) (found: $${have:-none})."; \
	    echo "Delete the deps/isetcam folder and run 'make deps' again."; exit 1; \
	  fi; \
	else \
	  echo "Fetching ISETCam $(ISETCAM_COMMIT) (one commit, no history) into deps/isetcam ..."; \
	  git init -q deps/isetcam && \
	  git -C deps/isetcam fetch -q --depth 1 "$(ISETCAM_URL)" "$(ISETCAM_COMMIT)" && \
	  git -C deps/isetcam -c advice.detachedHead=false checkout -q FETCH_HEAD && \
	  echo "Done: deps/isetcam is at $(ISETCAM_COMMIT)."; \
	fi

matlab-check: ## Check the MATLAB release, toolboxes and ISETCam commit
	@have=$$(git -C "$(ISETCAM_PATH)" rev-parse HEAD 2>/dev/null); \
	if [ "$$have" = "$(ISETCAM_COMMIT)" ]; then \
	  echo "ISETCam at $(ISETCAM_PATH) is at the pinned commit."; \
	else \
	  echo "WARNING: ISETCam at $(ISETCAM_PATH) is at $${have:-an unknown commit}, not the pinned $(ISETCAM_COMMIT)."; \
	fi
	$(call IN_MATLAB,pinholeEnvironmentCheck)
