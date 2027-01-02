SHELL := bash
.SHELLFLAGS := -euo pipefail -c
.DELETE_ON_ERROR:
.DEFAULT_GOAL := help

# Never use the developer's own kubeconfig: it may point at a real cluster.
# Every kubectl, helm and kind command run from this file sees only this one.
export KUBECONFIG := $(CURDIR)/.local/kubeconfig

PORT ?= 8080
NODE_MAJOR := $(shell cat .nvmrc)

SCANS := scan-secrets scan-code scan-dependencies scan-workflows scan-dockerfile scan-image check-pins check-exceptions scan-manifests scan-terraform test-image
GATE_TESTS := $(patsubst tests/gates/%.sh,%,$(wildcard tests/gates/test-*.sh))

.PHONY: help verify run check-node typecheck test build smoke image clean test-gates cluster-tools cluster-up cluster-down cluster-audit cluster-report test-cluster test-audit test-signatures scan-deployed-image aws-foundation-plan aws-foundation-apply aws-plan aws-up aws-deploy aws-test aws-status aws-down $(SCANS) $(GATE_TESTS)

help: ## Show this help
	@grep -hE '^[a-z-]+:.*## ' $(MAKEFILE_LIST) | awk -F':.*## ' '{printf "  %-18s %s\n", $$1, $$2}'

verify: ## Run every check, in parallel
	@$(MAKE) --no-print-directory -j4 --output-sync=target typecheck test smoke $(SCANS)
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

scan-secrets: ## Search the full Git history for credentials
	scripts/scan-secrets.sh

scan-code: ## Run Semgrep
	scripts/scan-code.sh

scan-dependencies: check-node ## Fail on high or critical npm advisories
	scripts/scan-dependencies.sh

scan-workflows: ## Check GitHub Actions files with zizmor
	scripts/scan-workflows.sh

scan-dockerfile: ## Lint the Dockerfile
	scripts/scan-dockerfile.sh

check-pins: ## Fail if any image is not pinned to a digest
	scripts/check-pins.sh

scan-manifests: ## Check Kubernetes manifests against schemas and policies
	scripts/scan-manifests.sh

scan-terraform: ## Check Terraform without AWS access
	scripts/scan-terraform.sh

check-exceptions: ## Fail if an accepted risk is incomplete or expired
	scripts/check-exceptions.sh

image: ## Build the image and save it to .local/image.tar
	scripts/build-image.sh

scan-image: image ## Scan the built image with Trivy
	scripts/scan-image.sh

scan-deployed-image: ## Scan the published image that k8s/ deploys
	scripts/scan-deployed-image.sh

test-image: image ## Run the built image under Kubernetes-like limits
	scripts/test-image.sh

test-gates: ## Prove that every gate blocks a bad input
	@$(MAKE) --no-print-directory -j4 --output-sync=target $(GATE_TESTS)
	@echo "test-gates: every gate works"

$(GATE_TESTS): check-node
	@tests/gates/$@.sh

cluster-tools: ## Download pinned kind, kubectl and helm to .local/bin
	scripts/install-cluster-tools.sh

cluster-up: ## Create the kind cluster, enforce the policies and deploy the service
	scripts/cluster-up.sh
	scripts/enforce-signatures.sh
	scripts/deploy.sh
	scripts/apply-policies.sh deny

cluster-audit: ## List running workloads that break a policy
	scripts/check-audit.sh

test-cluster: ## Prove that the cluster refuses bad workloads
	tests/cluster/test-admission.sh

test-audit: ## Prove that the audit finds workloads older than a policy
	tests/cluster/test-audit.sh

test-signatures: ## Prove that only our release workflow's images may run
	tests/cluster/test-signatures.sh

cluster-report: ## Show audit results and a Trivy summary of the cluster
	scripts/cluster-report.sh

cluster-down: ## Delete the kind cluster
	scripts/cluster-down.sh

aws-foundation-plan: ## Show what would change in the AWS foundation
	scripts/foundation.sh plan

aws-foundation-apply: ## Apply the saved AWS foundation plan
	scripts/foundation.sh apply

aws-plan: ## Show what the EKS cluster would create, and its cost
	scripts/eks.sh plan

aws-up: ## Create the EKS cluster from the saved plan (costs money)
	scripts/eks.sh up

aws-deploy: export TARGET := eks
aws-deploy: ## Enforce the policies on EKS and deploy the service from ECR
	scripts/cluster-up.sh
	scripts/enforce-signatures.sh
	scripts/deploy.sh
	scripts/apply-policies.sh deny

aws-test: export TARGET := eks
aws-test: ## Run the cluster gate tests on EKS
	tests/cluster/test-admission.sh
	tests/cluster/test-audit.sh
	tests/cluster/test-signatures.sh
	tests/cluster/test-eks.sh

aws-status: ## List what costs money in AWS now
	scripts/eks.sh status

aws-down: ## Destroy the EKS cluster and list anything left behind
	scripts/eks.sh down

clean: ## Remove installed packages and build output
	rm -rf app/node_modules app/dist
