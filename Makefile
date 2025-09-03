# Makefile
.DEFAULT_GOAL := help

COMPOSE ?= docker compose
PROFILES ?= db,cache # default set

help: ## List commands
	@grep -E '^[a-zA-Z_-]+:.*?## ' Makefile | awk 'BEGIN {FS = ":.*?## "}; {printf "\033[36m%-18s\033[0m %s\n", $$1, $$2}'

up: ## Up selected profiles (override with PROFILES="db,cache,kafka")
	$(COMPOSE) --profile $(PROFILES) up -d

down: ## Down (keep volumes)
	$(COMPOSE) down

reset: ## Down and remove volumes (data loss!)
	$(COMPOSE) down -v

ps: ## Show running services
	$(COMPOSE) ps

logs: ## Tail logs (SERVICE=name e.g., db)
	$(COMPOSE) logs -f $(SERVICE)

pull: ## Pull latest images
	$(COMPOSE) pull

config: ## Validate/render full config
	$(COMPOSE) config
