# ==============================================================================
# Makefile - Linux Administration & Monitoring Automation Project
# ==============================================================================
# Convenient shortcuts for provisioning, diagnostics, monitoring, and testing.
# ==============================================================================

SHELL := /bin/bash
.DEFAULT_GOAL := help

# Colors for terminal output
COLOR_RESET   := \033[0m
COLOR_BOLD    := \033[1m
COLOR_GREEN   := \033[0;32m
COLOR_BLUE    := \033[0;34m
COLOR_YELLOW  := \033[0;33m

.PHONY: help
help: ## Display available targets and descriptions
	@printf "\n$(COLOR_BOLD)$(COLOR_BLUE)========================================================================$(COLOR_RESET)\n"
	@printf " $(COLOR_BOLD)Linux Server Provisioning, Monitoring & CI/CD Platform$(COLOR_RESET)\n"
	@printf "$(COLOR_BOLD)$(COLOR_BLUE)========================================================================$(COLOR_RESET)\n\n"
	@printf "Usage: make $(COLOR_GREEN)<target>$(COLOR_RESET)\n\n"
	@awk 'BEGIN {FS = ":.*?## "} /^[a-zA-Z_-]+:.*?## / {printf "  $(COLOR_GREEN)%-20s$(COLOR_RESET) %s\n", $$1, $$2}' $(MAKEFILE_LIST)
	@printf "\n"

# ------------------------------------------------------------------------------
# Provisioning & Administration Targets
# ------------------------------------------------------------------------------
.PHONY: provision
provision: ## Run server provisioning (requires sudo privileges)
	@sudo ./scripts/provision.sh

.PHONY: provision-dry-run
provision-dry-run: ## Simulate server provisioning without modifying system state
	@./scripts/provision.sh --dry-run

.PHONY: provision-check
provision-check: ## Verify current system state against configuration definitions
	@./scripts/provision.sh --check

.PHONY: ssh-setup
ssh-setup: ## Configure and harden OpenSSH Server (requires sudo privileges)
	@sudo ./scripts/ssh-setup.sh

.PHONY: ssh-check
ssh-check: ## Inspect OpenSSH Server status, configuration, and listening ports
	@./scripts/ssh-setup.sh --check

.PHONY: ssh-keys
ssh-keys: ## Display step-by-step ED25519 key generation instructions
	@./scripts/ssh-setup.sh --key-instructions

# ------------------------------------------------------------------------------
# Diagnostics & Operations
# ------------------------------------------------------------------------------
.PHONY: health-check
health-check: ## Run system resource diagnostic report
	@./scripts/health-check.sh

.PHONY: health-check-json
health-check-json: ## Export system resource diagnostic report in JSON format
	@./scripts/health-check.sh --json

.PHONY: backup
backup: ## Create a timestamped, checksummed backup archive of configurations
	@./scripts/backup.sh

# ------------------------------------------------------------------------------
# Docker Monitoring Stack
# ------------------------------------------------------------------------------
.PHONY: docker-up
docker-up: ## Start Prometheus, Node Exporter, Grafana & Alertmanager containers
	@cd monitoring && docker compose up -d

.PHONY: docker-down
docker-down: ## Stop all monitoring containers
	@cd monitoring && docker compose down

.PHONY: docker-status
docker-status: ## Show running monitoring container status
	@cd monitoring && docker compose ps

.PHONY: docker-logs
docker-logs: ## View aggregated logs from all monitoring containers
	@cd monitoring && docker compose logs -f

# ------------------------------------------------------------------------------
# Testing & Quality Assurance
# ------------------------------------------------------------------------------
.PHONY: test
test: ## Run the complete automated test suite
	@./tests/run_tests.sh

.PHONY: lint
lint: ## Run ShellCheck static analysis across all scripts and test files
	@docker run --rm -v "$$(pwd):/mnt:ro" koalaman/shellcheck:stable \
		/mnt/scripts/common.sh /mnt/scripts/provision.sh /mnt/scripts/health-check.sh \
		/mnt/scripts/backup.sh /mnt/scripts/ssh-setup.sh /mnt/tests/test_provision.sh \
		/mnt/tests/test_health_check.sh /mnt/tests/test_permissions.sh /mnt/tests/run_tests.sh

.PHONY: clean
clean: ## Remove temporary logs and backup archives
	@rm -f logs/*.log backups/*.tar.gz backups/*.sha256
	@printf "$(COLOR_GREEN)Cleaned logs and backup files.$(COLOR_RESET)\n"

# ------------------------------------------------------------------------------
# Web Management Console & Visualizer
# ------------------------------------------------------------------------------
.PHONY: web
web: ## Launch the interactive Web Management Console (port 8080)
	@printf "$(COLOR_GREEN)Starting Web Management Console at http://localhost:8080...$(COLOR_RESET)\n"
	@python3 -m http.server 8080 --directory web 2>/dev/null || python -m http.server 8080 --directory web

.PHONY: demo
demo: ## Launch complete demo environment (Web Console on port 8080)
	@printf "$(COLOR_GREEN)Starting complete demo environment at http://localhost:8080...$(COLOR_RESET)\n"
	@python3 -m http.server 8080 --directory web 2>/dev/null || python -m http.server 8080 --directory web
