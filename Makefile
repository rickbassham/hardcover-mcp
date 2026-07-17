.DEFAULT_GOAL := help

.PHONY: help
help: ## Show this help message
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | sort | awk 'BEGIN {FS = ":.*?## "}; {printf "\033[36m%-15s\033[0m %s\n", $$1, $$2}'

.PHONY: build
build: ## Build the project
	cargo build

.PHONY: release
release: ## Build the project in release mode
	cargo build --release

.PHONY: test
test: ## Run tests
	cargo test

.PHONY: lint
lint: ## Run clippy with warnings as errors
	cargo clippy --all-targets -- -D warnings

.PHONY: format
format: ## Format the code
	cargo fmt

.PHONY: format-check
format-check: ## Check code formatting without making changes
	cargo fmt --check

.PHONY: check
check: ## Run cargo check
	cargo check
