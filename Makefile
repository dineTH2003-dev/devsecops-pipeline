SHELL := bash
.SHELLFLAGS := -euo pipefail -c
.DELETE_ON_ERROR:
.DEFAULT_GOAL := help

# Never use the developer's own kubeconfig: it may point at a real cluster.
# Every kubectl, helm and kind command run from this file sees only this one.
export KUBECONFIG := $(CURDIR)/.local/kubeconfig

PORT ?= 8080
NODE_MAJOR := $(shell cat .nvmrc)

.PHONY: help verify run check-node typecheck test build smoke audit clean

help: ## Show this help
	@grep -hE '^[a-z-]+:.*## ' $(MAKEFILE_LIST) | awk -F':.*## ' '{printf "  %-12s %s\n", $$1, $$2}'

verify: ## Run every check, in parallel
	@$(MAKE) --no-print-directory -j4 --output-sync=target typecheck test smoke audit
	@echo "verify: all checks passed"

run: build ## Build and start the service (PORT=8080)
	cd app && PORT=$(PORT) exec node dist/main.js

check-node:
	@found=$$(node -p 'process.versions.node.split(".")[0]' 2>/dev/null || echo none); \
	if [ "$$found" != "$(NODE_MAJOR)" ]; then \
	  echo "Node.js $(NODE_MAJOR) is required (found $$found). Run: nvm install $(NODE_MAJOR) && nvm use" >&2; exit 1; \
	fi

# Reinstalls only when the manifest or lockfile changes. npm ci checks every hash.
app/node_modules/.installed: app/package.json app/package-lock.json app/.npmrc | check-node
	cd app && npm ci --prefer-offline --no-audit --no-fund
	@touch $@

typecheck: app/node_modules/.installed ## Check types
	cd app && npm run -s typecheck

test: app/node_modules/.installed ## Run unit and HTTP tests
	cd app && npm test --silent

build: app/node_modules/.installed ## Compile to app/dist
	rm -rf app/dist
	cd app && npm run -s build

smoke: build ## Start the compiled service and check it
	cd app && npm run -s smoke

audit: app/node_modules/.installed ## Fail on high or critical advisories
	cd app && npm audit --audit-level=high

clean: ## Remove installed packages and build output
	rm -rf app/node_modules app/dist
