#!/bin/bash

# Multi-Environment Management Script for DataStack
# Usage: ./manage-environments.sh <environment> <action>

set -euo pipefail

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Configuration
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BASE_DIR="$(dirname "$(dirname "$SCRIPT_DIR")")"
ENVIRONMENTS=("development" "staging" "production")

# Helper functions
log_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

log_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

log_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Check if environment is valid
validate_environment() {
    local env=$1
    if [[ ! " ${ENVIRONMENTS[@]} " =~ " ${env} " ]]; then
        log_error "Invalid environment: $env"
        log_info "Available environments: ${ENVIRONMENTS[*]}"
        exit 1
    fi
}

# Load environment configuration
load_env_config() {
    local env=$1
    local env_file="$BASE_DIR/$env/.env.dev"
    if [[ "$env" == "staging" ]]; then
        env_file="$BASE_DIR/$env/.env.staging"
    elif [[ "$env" == "production" ]]; then
        env_file="$BASE_DIR/$env/.env.prod"
    fi
    
    if [[ -f "$env_file" ]]; then
        log_info "Loading configuration for $env environment"
        set -a
        source "$env_file"
        set +a
    else
        log_warning "No environment file found: $env_file"
        if [[ "$env" == "production" ]]; then
            log_error "Production environment requires .env.prod file"
            log_info "Copy .env.prod.template to .env.prod and configure it"
            exit 1
        fi
    fi
}

# Get Docker Compose file for environment
get_compose_file() {
    local env=$1
    case $env in
        "development")
            echo "$BASE_DIR/development/docker-compose.dev.yml"
            ;;
        "staging")
            echo "$BASE_DIR/staging/docker-compose.staging.yml"
            ;;
        "production")
            echo "$BASE_DIR/production/docker-compose.prod.yml"
            ;;
    esac
}

# Execute Docker Compose command
execute_compose() {
    local env=$1
    local action=$2
    local compose_file=$(get_compose_file "$env")
    
    cd "$BASE_DIR/$env"
    
    case $action in
        "up"|"start")
            log_info "Starting $env environment..."
            docker compose -f "$compose_file" up -d
            log_success "$env environment started successfully"
            show_service_urls "$env"
            ;;
        "down"|"stop")
            log_info "Stopping $env environment..."
            docker compose -f "$compose_file" down
            log_success "$env environment stopped"
            ;;
        "restart")
            log_info "Restarting $env environment..."
            docker compose -f "$compose_file" down
            docker compose -f "$compose_file" up -d
            log_success "$env environment restarted"
            ;;
        "logs")
            docker compose -f "$compose_file" logs -f
            ;;
        "status")
            docker compose -f "$compose_file" ps
            ;;
        "build")
            log_info "Building images for $env environment..."
            docker compose -f "$compose_file" build --no-cache
            log_success "Images built successfully"
            ;;
        "pull")
            log_info "Pulling latest images for $env environment..."
            docker compose -f "$compose_file" pull
            log_success "Images updated"
            ;;
        "clean")
            log_info "Cleaning up $env environment..."
            docker compose -f "$compose_file" down -v --remove-orphans
            docker system prune -f
            log_success "$env environment cleaned"
            ;;
        *)
            log_error "Unknown action: $action"
            show_usage
            exit 1
            ;;
    esac
}

# Show service URLs for environment
show_service_urls() {
    local env=$1
    
    log_success "Service URLs for $env environment:"
    
    case $env in
        "development")
            echo "  📊 Superset:   http://localhost:8089"
            echo "  🗄️  pgAdmin:    http://localhost:5051"
            echo "  🔗 PostgREST:  http://localhost:3001"
            echo "  📚 Swagger UI: http://localhost:8082"
            echo "  🐘 PostgreSQL: localhost:5433"
            echo "  🔴 Redis:      localhost:6380"
            ;;
        "staging")
            echo "  📊 Superset:   http://localhost:8090"
            echo "  🗄️  pgAdmin:    http://localhost:5052"
            echo "  🔗 PostgREST:  http://localhost:3002"
            echo "  📚 Swagger UI: http://localhost:8083"
            echo "  📈 Prometheus: http://localhost:9091"
            echo "  🐘 PostgreSQL: localhost:5434"
            echo "  🔴 Redis:      localhost:6381"
            ;;
        "production")
            echo "  📊 Superset:   http://localhost:8091"
            echo "  🗄️  pgAdmin:    http://localhost:5053"
            echo "  🔗 PostgREST:  http://localhost:3003"
            echo "  📚 Swagger UI: http://localhost:8084"
            echo "  📈 Prometheus: http://localhost:9092"
            echo "  📊 Grafana:    http://localhost:3010"
            echo "  🌐 Nginx:      http://localhost:80"
            echo "  🐘 PostgreSQL: localhost:5435"
            echo "  🔴 Redis:      localhost:6382"
            ;;
    esac
}

# Show usage information
show_usage() {
    echo "Usage: $0 <environment> <action>"
    echo ""
    echo "Environments:"
    echo "  development  - Local development environment"
    echo "  staging      - Staging/testing environment"
    echo "  production   - Production environment"
    echo ""
    echo "Actions:"
    echo "  start/up     - Start the environment"
    echo "  stop/down    - Stop the environment"
    echo "  restart      - Restart the environment"
    echo "  status       - Show service status"
    echo "  logs         - Show service logs"
    echo "  build        - Build Docker images"
    echo "  pull         - Pull latest images"
    echo "  clean        - Clean up environment"
    echo ""
    echo "Examples:"
    echo "  $0 development start"
    echo "  $0 staging status"
    echo "  $0 production logs"
}

# Health check for environment
health_check() {
    local env=$1
    local compose_file=$(get_compose_file "$env")
    
    cd "$BASE_DIR/$env"
    
    log_info "Performing health check for $env environment..."
    
    # Check if services are running
    local running_services=$(docker compose -f "$compose_file" ps --services --filter "status=running")
    local all_services=$(docker compose -f "$compose_file" ps --services)
    
    echo "Running services: $(echo "$running_services" | wc -l)"
    echo "Total services: $(echo "$all_services" | wc -l)"
    
    # Check specific service health
    case $env in
        "development"|"staging"|"production")
            local postgres_container="postgres_db_$env"
            if docker ps --filter "name=$postgres_container" --filter "status=running" | grep -q "$postgres_container"; then
                log_success "PostgreSQL is running"
            else
                log_error "PostgreSQL is not running"
            fi
            ;;
    esac
}

# Backup database
backup_database() {
    local env=$1
    local timestamp=$(date +"%Y%m%d_%H%M%S")
    local backup_dir="$BASE_DIR/$env/backups"
    
    mkdir -p "$backup_dir"
    
    case $env in
        "development")
            local container="postgres_db_dev"
            local db_user="dev_admin"
            local db_name="datastack_dev"
            ;;
        "staging")
            local container="postgres_db_staging"
            local db_user="staging_admin"
            local db_name="datastack_staging"
            ;;
        "production")
            local container="postgres_db_prod"
            local db_user="${POSTGRES_USER:-prod_admin}"
            local db_name="${POSTGRES_DB:-datastack_production}"
            ;;
    esac
    
    local backup_file="$backup_dir/${env}_backup_${timestamp}.sql"
    
    log_info "Creating backup for $env environment..."
    docker exec "$container" pg_dump -U "$db_user" "$db_name" > "$backup_file"
    
    # Compress backup
    gzip "$backup_file"
    log_success "Backup created: ${backup_file}.gz"
}

# Main execution
main() {
    if [[ $# -lt 1 ]]; then
        show_usage
        exit 1
    fi
    
    local env=$1
    local action=${2:-"status"}
    
    # Special commands that don't require environment validation
    case $env in
        "help"|"-h"|"--help")
            show_usage
            exit 0
            ;;
        "list")
            log_info "Available environments: ${ENVIRONMENTS[*]}"
            exit 0
            ;;
    esac
    
    validate_environment "$env"
    load_env_config "$env"
    
    case $action in
        "health")
            health_check "$env"
            ;;
        "backup")
            backup_database "$env"
            ;;
        *)
            execute_compose "$env" "$action"
            ;;
    esac
}

# Run main function with all arguments
main "$@"