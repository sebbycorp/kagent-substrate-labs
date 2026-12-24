.DEFAULT_GOAL := help
SHELL := /usr/bin/env bash
S := scripts

.PHONY: help
help:
	@grep -hE '^[a-zA-Z0-9_-]+:.*## ' $(MAKEFILE_LIST) | awk -F':.*## ' '{printf "  %-12s %s\n", $$1, $$2}'

.PHONY: up
up: prereqs kind keycloak certs kagent sts apps agent ## Build the enterprise demo cluster
	@echo
	@echo "Done. Next: make pf, then follow README.md"

.PHONY: prereqs
prereqs: ## Check tools and license keys, then download the enterprise kagent CLI
	@$(S)/00-prereqs.sh

.PHONY: kind
kind: ## Create the kind cluster
	@$(S)/01-kind.sh

.PHONY: keycloak
keycloak: ## Deploy Keycloak with alice and bob
	@$(S)/02-keycloak.sh

.PHONY: certs
certs: ## Issue TLS certificates for the whoami destinations
	@$(S)/03-certs.sh

.PHONY: kagent
kagent: ## Install enterprise kagent, token propagation, and OBO
	@$(S)/04-kagent.sh

.PHONY: sts
sts: ## Install the agentgateway STS
	@$(S)/05-sts.sh

.PHONY: apps
apps: ## Build and deploy the whoami destinations and the scripted model
	@$(S)/06-apps.sh

.PHONY: agent
agent: ## Create the demo Agent and its MCP servers
	@$(S)/07-agent.sh

.PHONY: pf
pf: ## Start port-forwards for Keycloak, the API, and the UI
	@$(S)/pf.sh start

.PHONY: demo
demo: ## Run Alice's turn and show what each party saw
	@$(S)/ask.sh alice "call all tools" --new
	@$(S)/inspect.sh all

.PHONY: down
down: ## Delete the kind cluster and local lab state
	@$(S)/pf.sh stop || true
	kind delete cluster --name $${CLUSTER_NAME:-kagent-obo}
	@rm -rf .out
