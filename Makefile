# Customer Support AI Agent - Makefile
# Convenient shortcuts for common Docker Compose operations

.PHONY: help dev prod prod-monitoring stop logs status backup update clean

# Default target
.DEFAULT_GOAL := help

# Variables
COMPOSE_FILE = docker-compose.yml
PROD_COMPOSE_FILE = docker-compose.prod.yml
ENV_FILE = .env
PROD_ENV_FILE = .env.prod

# Colors
GREEN = \033[0;32m
YELLOW = \033[1;33m
BLUE = \033[0;34m
NC = \033[0m

help: ## Show this help message
	@echo "$(BLUE)Customer Support AI Agent - Available Commands$(NC)"
	@echo ""
	@echo "$(GREEN)Development:$(NC)"
	@awk 'BEGIN {FS = ":.*?## "} /^[a-zA-Z_-]+:.*?## / {printf "  $(YELLOW)%-15s$(NC) %s\n", $$1, $$2}' $(MAKEFILE_LIST)
	@echo ""
	@echo "$(GREEN)Production:$(NC)"
	@awk 'BEGIN {FS = ":.*?## "} /^[a-zA-Z_-]+-prod.*?## / {printf "  $(YELLOW)%-15s$(NC) %s\n", $$1, $$2}' $(MAKEFILE_LIST)
	@echo ""
	@echo "$(GREEN)Monitoring:$(NC)"
	@awk 'BEGIN {FS = ":.*?## "} /^[a-zA-Z_-]+-mon.*?## / {printf "  $(YELLOW)%-15s$(NC) %s\n", $$1, $$2}' $(MAKEFILE_LIST)
	@echo ""
	@echo "$(GREEN)Utilities:$(NC)"
	@awk 'BEGIN {FS = ":.*?## "} /^[a-zA-Z_-]+-(backup|clean|logs).*?## / {printf "  $(YELLOW)%-15s$(NC) %s\n", $$1, $$2}' $(MAKEFILE_LIST)

# Development commands
dev: ## Start development environment
	@echo "$(BLUE)Starting development environment...$(NC)"
	docker-compose up -d
	@echo "$(GREEN)Development environment started!$(NC)"
	@echo "Frontend: http://localhost:3000"
	@echo "Backend:  http://localhost:8000"
	@echo "API Docs: http://localhost:8000/docs"

dev-build: ## Build and start development environment
	@echo "$(BLUE)Building and starting development environment...$(NC)"
	docker-compose up -d --build
	@echo "$(GREEN)Development environment started!$(NC)"

dev-logs: ## Show development logs
	docker-compose logs -f

dev-status: ## Show development service status
	docker-compose ps

dev-shell-backend: ## Open shell in backend container
	docker-compose exec backend bash

dev-shell-frontend: ## Open shell in frontend container
	docker-compose exec frontend sh

# Production commands
prod: ## Start production environment
	@echo "$(BLUE)Starting production environment...$(NC)"
	docker-compose -f $(PROD_COMPOSE_FILE) --env-file $(PROD_ENV_FILE) up -d
	@echo "$(GREEN)Production environment started!$(NC)"
	@echo "Application: http://localhost"

prod-build: ## Build and start production environment
	@echo "$(BLUE)Building and starting production environment...$(NC)"
	docker-compose -f $(PROD_COMPOSE_FILE) --env-file $(PROD_ENV_FILE) up -d --build
	@echo "$(GREEN)Production environment started!$(NC)"

prod-logs: ## Show production logs
	docker-compose -f $(PROD_COMPOSE_FILE) --env-file $(PROD_ENV_FILE) logs -f

prod-status: ## Show production service status
	docker-compose -f $(PROD_COMPOSE_FILE) --env-file $(PROD_ENV_FILE) ps

prod-logs-backend: ## Show production backend logs
	docker-compose -f $(PROD_COMPOSE_FILE) --env-file $(PROD_ENV_FILE) logs -f backend

prod-logs-frontend: ## Show production frontend logs
	docker-compose -f $(PROD_COMPOSE_FILE) --env-file $(PROD_ENV_FILE) logs -f frontend

# Monitoring commands
prod-mon: ## Start production with monitoring stack
	@echo "$(BLUE)Starting production with monitoring...$(NC)"
	docker-compose -f $(PROD_COMPOSE_FILE) --env-file $(PROD_ENV_FILE) --profile monitoring up -d
	@echo "$(GREEN)Production with monitoring started!$(NC)"
	@echo "Application: http://localhost"
	@echo "Prometheus:  http://localhost:9090"
	@echo "Grafana:     http://localhost:3001"

# Service management
stop: ## Stop development services
	@echo "$(BLUE)Stopping development services...$(NC)"
	docker-compose down

stop-prod: ## Stop production services
	@echo "$(BLUE)Stopping production services...$(NC)"
	docker-compose -f $(PROD_COMPOSE_FILE) --env-file $(PROD_ENV_FILE) down

stop-all: ## Stop all services (dev and prod)
	@echo "$(BLUE)Stopping all services...$(NC)"
	docker-compose down || true
	docker-compose -f $(PROD_COMPOSE_FILE) --env-file $(PROD_ENV_FILE) down || true

# Database operations
db-backup: ## Create database backup
	@echo "$(BLUE)Creating database backup...$(NC)"
	mkdir -p ./backups
	docker-compose -f $(PROD_COMPOSE_FILE) --env-file $(PROD_ENV_FILE) exec -T postgres pg_dump -U postgres customer_support > ./backups/backup_$(shell date +%Y%m%d_%H%M%S).sql
	@echo "$(GREEN)Database backup created in ./backups/$(NC)"

db-restore: ## Restore database from backup (specify FILE=backup.sql)
	@if [ -z "$(FILE)" ]; then echo "$(RED)Please specify FILE=backup.sql$(NC)"; exit 1; fi
	@echo "$(BLUE)Restoring database from $(FILE)...$(NC)"
	docker-compose -f $(PROD_COMPOSE_FILE) --env-file $(PROD_ENV_FILE) exec -T postgres psql -U postgres customer_support < $(FILE)
	@echo "$(GREEN)Database restored!$(NC)"

db-shell: ## Open PostgreSQL shell
	docker-compose -f $(PROD_COMPOSE_FILE) --env-file $(PROD_ENV_FILE) exec postgres psql -U postgres customer_support

# Update commands
update: ## Update development images and restart
	@echo "$(BLUE)Updating development services...$(NC)"
	docker-compose pull
	docker-compose up -d
	@echo "$(GREEN)Development services updated!$(NC)"

update-prod: ## Update production images and restart
	@echo "$(BLUE)Updating production services...$(NC)"
	docker-compose -f $(PROD_COMPOSE_FILE) --env-file $(PROD_ENV_FILE) pull
	docker-compose -f $(PROD_COMPOSE_FILE) --env-file $(PROD_ENV_FILE) up -d
	@echo "$(GREEN)Production services updated!$(NC)"

# Maintenance commands
clean: ## Clean up Docker resources (images, volumes, networks)
	@echo "$(BLUE)Cleaning up Docker resources...$(NC)"
	docker system prune -f
	docker volume prune -f
	@echo "$(GREEN)Cleanup complete!$(NC)"

clean-all: ## Remove all Docker resources including data
	@echo "$(YELLOW)WARNING: This will remove ALL Docker resources including data!$(NC)"
	@read -p "Are you sure? [y/N] " confirm && [ "$$confirm" = "y" ]
	docker-compose down -v
	docker-compose -f $(PROD_COMPOSE_FILE) --env-file $(PROD_ENV_FILE) down -v
	docker system prune -af
	docker volume prune -f
	@echo "$(GREEN)All resources removed!$(NC)"

clean-images: ## Remove all Docker images
	@echo "$(YELLOW)WARNING: This will remove ALL images!$(NC)"
	@read -p "Are you sure? [y/N] " confirm && [ "$$confirm" = "y" ]
	docker rmi -f $$(docker images -aq)
	@echo "$(GREEN)All images removed!$(NC)"

# Logs and monitoring
logs: ## Show all service logs (development)
	docker-compose logs -f

logs-prod: ## Show all service logs (production)
	docker-compose -f $(PROD_COMPOSE_FILE) --env-file $(PROD_ENV_FILE) logs -f

logs-backend: ## Show backend logs
	docker-compose logs -f backend || docker-compose -f $(PROD_COMPOSE_FILE) --env-file $(PROD_ENV_FILE) logs -f backend

logs-frontend: ## Show frontend logs
	docker-compose logs -f frontend || docker-compose -f $(PROD_COMPOSE_FILE) --env-file $(PROD_ENV_FILE) logs -f frontend

logs-db: ## Show database logs
	docker-compose logs postgres || docker-compose -f $(PROD_COMPOSE_FILE) --env-file $(PROD_ENV_FILE) logs postgres

logs-redis: ## Show Redis logs
	docker-compose logs redis || docker-compose -f $(PROD_COMPOSE_FILE) --env-file $(PROD_ENV_FILE) logs redis

# Status and health checks
status: ## Show development service status
	docker-compose ps

status-prod: ## Show production service status
	docker-compose -f $(PROD_COMPOSE_FILE) --env-file $(PROD_ENV_FILE) ps

health: ## Check service health
	@echo "$(BLUE)Checking service health...$(NC)"
	@echo "Development services:"
	@docker-compose ps || echo "No development services running"
	@echo ""
	@echo "Production services:"
	@docker-compose -f $(PROD_COMPOSE_FILE) --env-file $(PROD_ENV_FILE) ps || echo "No production services running"

# Security and setup
setup: ## Initial setup (copy env files, create directories)
	@echo "$(BLUE)Setting up environment...$(NC)"
	@if [ ! -f .env ]; then cp .env.example .env && echo "$(GREEN).env created from template$(NC)"; fi
	@if [ ! -f .env.prod ]; then cp .env.example .env.prod && echo "$(GREEN).env.prod created from template$(NC)"; fi
	@mkdir -p ./data/{postgres,redis,chromadb,prometheus,grafana}
	@mkdir -p ./logs
	@mkdir -p ./backups
	@mkdir -p ./docker/ssl
	@echo "$(GREEN)Setup complete! Edit .env and .env.prod files before running services$(NC)"

security-check: ## Run security checks on configuration
	@echo "$(BLUE)Running security checks...$(NC)"
	@if grep -q "your-secret-key-here" .env 2>/dev/null; then echo "$(RED)WARNING: Default secret key found in .env$(NC)"; fi
	@if grep -q "your-secret-key-here" .env.prod 2>/dev/null; then echo "$(RED)WARNING: Default secret key found in .env.prod$(NC)"; fi
	@if grep -q "postgres123" .env.prod 2>/dev/null; then echo "$(RED)WARNING: Default database password found in .env.prod$(NC)"; fi
	@echo "$(GREEN)Security check complete!$(NC)"

# Environment management
env-edit: ## Edit environment file
	@${EDITOR:-nano} .env

env-edit-prod: ## Edit production environment file
	@${EDITOR:-nano} .env.prod

env-show: ## Show current environment variables (masked)
	@echo "$(BLUE)Environment variables (masked for security):$(NC)"
	@grep -v '^#' .env | grep '=' | sed 's/=.*/=***HIDDEN***/' || echo "No .env file found"

env-show-prod: ## Show production environment variables (masked)
	@echo "$(BLUE)Production environment variables (masked for security):$(NC)"
	@grep -v '^#' .env.prod | grep '=' | sed 's/=.*/=***HIDDEN***/' || echo "No .env.prod file found"

# Testing
test: ## Run tests (if available)
	@echo "$(BLUE)Running tests...$(NC)"
	@if docker-compose exec -T backend python -m pytest tests/ -v; then echo "$(GREEN)Tests passed!$(NC)"; else echo "$(RED)Tests failed!$(NC)"; fi

test-integration: ## Run integration tests
	@echo "$(BLUE)Running integration tests...$(NC)"
	@if docker-compose exec -T backend python -m pytest tests/integration/ -v; then echo "$(GREEN)Integration tests passed!$(NC)"; else echo "$(RED)Integration tests failed!$(NC)"; fi

# Performance and scaling
scale-backend: ## Scale backend service (specify NUM=n)
	@if [ -z "$(NUM)" ]; then echo "$(RED)Please specify NUM=n (e.g., make scale-backend NUM=3)$(NC)"; exit 1; fi
	@echo "$(BLUE)Scaling backend to $(NUM) instances...$(NC)"
	docker-compose -f $(PROD_COMPOSE_FILE) --env-file $(PROD_ENV_FILE) up -d --scale backend=$(NUM)

scale-frontend: ## Scale frontend service (specify NUM=n)
	@if [ -z "$(NUM)" ]; then echo "$(RED)Please specify NUM=n (e.g., make scale-frontend NUM=2)$(NC)"; exit 1; fi
	@echo "$(BLUE)Scaling frontend to $(NUM) instances...$(NC)"
	docker-compose -f $(PROD_COMPOSE_FILE) --env-file $(PROD_ENV_FILE) up -d --scale frontend=$(NUM)

# Resource monitoring
stats: ## Show container resource usage
	docker stats

top: ## Show running processes in containers
	docker-compose top

inspect-backend: ## Inspect backend container
	docker-compose inspect backend || docker-compose -f $(PROD_COMPOSE_FILE) --env-file $(PROD_ENV_FILE) inspect backend