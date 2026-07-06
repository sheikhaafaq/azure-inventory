.PHONY: run run-fast lint test package clean help

SHELL := /bin/bash

help: ## Show this help
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | sort | awk 'BEGIN {FS = ":.*?## "}; {printf "\033[36m%-15s\033[0m %s\n", $$1, $$2}'

run: ## Run full inventory (all modules + metrics)
	./bin/azure-inventory

run-fast: ## Run inventory without metrics (faster)
	./bin/azure-inventory --skip-metrics

run-compute: ## Run only compute module
	./bin/azure-inventory --modules compute

run-networking: ## Run only networking module
	./bin/azure-inventory --modules networking

lint: ## Check scripts for common errors
	@echo "Checking bash syntax..."
	@for f in bin/azure-inventory lib/*.sh modules/*.sh; do \
		bash -n "$$f" && echo "  ✓ $$f" || echo "  ✗ $$f"; \
	done
	@echo ""
	@echo "Checking for common issues..."
	@grep -rn 'rm -rf /' modules/ lib/ bin/ && echo "  ✗ Dangerous rm found!" || echo "  ✓ No dangerous rm"
	@grep -rn 'eval' modules/ bin/ && echo "  ⚠ Unexpected eval found" || echo "  ✓ eval usage is controlled (lib/common.sh only)"

test: lint ## Run lint + test with empty subscription
	@echo ""
	@echo "Running smoke test..."
	./bin/azure-inventory --modules compute --skip-metrics
	@echo ""
	@echo "✓ Smoke test passed"

package: ## Create distributable tar.gz
	@VERSION=$$(date +%Y%m%d); \
	tar -czf azure-inventory-$$VERSION.tar.gz \
		--exclude='.git' \
		--exclude='azure-export-*' \
		bin/ lib/ modules/ config/ docs/ README.md Makefile; \
	echo "✓ Package created: azure-inventory-$$VERSION.tar.gz"

install: ## Install to /usr/local/bin (symlink)
	@ln -sf "$(PWD)/bin/azure-inventory" /usr/local/bin/azure-inventory
	@echo "✓ Installed: azure-inventory → /usr/local/bin/azure-inventory"

uninstall: ## Remove from /usr/local/bin
	@rm -f /usr/local/bin/azure-inventory
	@echo "✓ Uninstalled"

clean: ## Remove export output directories
	rm -rf azure-export-*
	@echo "✓ Cleaned export directories"
