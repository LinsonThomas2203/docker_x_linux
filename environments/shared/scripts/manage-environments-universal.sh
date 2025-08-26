#!/bin/bash

# Universal Environment Manager with Permission Handling
# Handles storage permission issues across different Ubuntu systems

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

# Functions for colored output
log_info() { echo -e "${BLUE}ℹ️  $1${NC}"; }
log_success() { echo -e "${GREEN}✅ $1${NC}"; }
log_warning() { echo -e "${YELLOW}⚠️  $1${NC}"; }
log_error() { echo -e "${RED}❌ $1${NC}"; }

# Get script directory and project root
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/../../.." && pwd)"

# Export user IDs for Docker Compose (avoid readonly UID variable)
export HOST_UID=$(id -u)
export HOST_GID=$(id -g)

show_usage() {
    echo "Usage: $0 <environment> <command> [options]"
    echo
    echo "Environments:"
    echo "  development  - Local development environment"
    echo "  staging      - Staging environment with monitoring"
    echo "  production   - Production environment with full features"
    echo
    echo "Commands:"
    echo "  start        - Start the environment"
    echo "  stop         - Stop the environment"
    echo "  restart      - Restart the environment"
    echo "  status       - Show environment status"
    echo "  logs         - Show container logs"
    echo "  health       - Check service health"
    echo "  clean        - Remove containers and volumes"
    echo "  fix-perms    - Fix permission issues"
    echo "  build        - Rebuild containers"
    echo
    echo "Options:"
    echo "  --universal  - Use universal permission-safe configurations"
    echo "  --force      - Force operation without confirmation"
    echo
    echo "Examples:"
    echo "  $0 development start --universal"
    echo "  $0 development fix-perms"
    echo "  $0 development logs superset_dev"
}

# Function to check prerequisites
check_prerequisites() {
    log_info "Checking prerequisites..."
    
    # Check if Docker is installed
    if ! command -v docker >/dev/null 2>&1; then
        log_error "Docker is not installed. Please install Docker first."
        exit 1
    fi
    
    # Check if Docker Compose is available
    if ! docker compose version >/dev/null 2>&1; then
        log_error "Docker Compose V2 is not available. Please enable it in Docker Desktop."
        exit 1
    fi
    
    # Check if Docker is running
    if ! docker info >/dev/null 2>&1; then
        log_error "Docker is not running. Please start Docker service."
        exit 1
    fi
    
    # Check Docker group membership
    if ! groups | grep -q docker; then
        log_warning "Current user is not in docker group. Some operations may require sudo."
    fi
    
    log_success "Prerequisites check passed"
}

# Function to prepare volumes directory
prepare_volumes() {
    local env="$1"
    
    log_info "Preparing volume directories for $env environment..."
    
    local volumes_dir="$PROJECT_ROOT/volumes"
    mkdir -p "$volumes_dir"
    
    # Create environment-specific volume directories
    local vol_dirs=(
        "postgres_$env"
        "redis_$env"
        "superset_$env"
        "pgadmin_$env"
    )
    
    if [ "$env" = "production" ] || [ "$env" = "staging" ]; then
        vol_dirs+=("grafana_data" "prometheus_data")
    fi
    
    for dir in "${vol_dirs[@]}"; do
        local full_path="$volumes_dir/$dir"
        mkdir -p "$full_path"
        
        # Set appropriate ownership based on service
        case "$dir" in
            postgres_*)
                # PostgreSQL uses UID 999 in container
                sudo chown -R 999:999 "$full_path" 2>/dev/null || chown -R "$HOST_UID:$HOST_GID" "$full_path"
                chmod 700 "$full_path"
                ;;
            pgadmin_*)
                # pgAdmin uses UID 5050 in container
                sudo chown -R 5050:5050 "$full_path" 2>/dev/null || chown -R "$HOST_UID:$HOST_GID" "$full_path"
                chmod 755 "$full_path"
                ;;
            *)
                # Other services use current user
                chown -R "$HOST_UID:$HOST_GID" "$full_path"
                chmod 755 "$full_path"
                ;;
        esac
    done
    
    log_success "Volume directories prepared"
}

# Function to fix permissions
fix_permissions() {
    local env="$1"
    
    log_info "Fixing permissions for $env environment..."
    
    # Run the universal permission fix script
    if [ -f "$SCRIPT_DIR/fix-permissions.sh" ]; then
        bash "$SCRIPT_DIR/fix-permissions.sh"
    else
        log_warning "Universal permission fix script not found, running basic fix..."
        
        # Basic permission fix
        find "$PROJECT_ROOT" -name "*.sh" -type f -exec chmod +x {} \;
        prepare_volumes "$env"
    fi
    
    log_success "Permissions fixed for $env environment"
}

# Function to get compose file path
get_compose_file() {
    local env="$1"
    local universal="$2"
    
    local env_dir="$PROJECT_ROOT/environments/$env"
    
    if [ "$universal" = "true" ]; then
        case "$env" in
            development) echo "$env_dir/docker-compose.dev.universal.yml" ;;
            staging) echo "$env_dir/docker-compose.staging.universal.yml" ;;
            production) echo "$env_dir/docker-compose.prod.universal.yml" ;;
        esac
    else
        case "$env" in
            development) echo "$env_dir/docker-compose.dev.yml" ;;
            staging) echo "$env_dir/docker-compose.staging.yml" ;;
            production) echo "$env_dir/docker-compose.prod.yml" ;;
        esac
    fi
}

# Function to get env file path
get_env_file() {
    local env="$1"
    local env_dir="$PROJECT_ROOT/environments/$env"
    
    case "$env" in
        development) echo "$env_dir/.env.dev" ;;
        staging) echo "$env_dir/.env.staging" ;;
        production) echo "$env_dir/.env.prod" ;;
    esac
}

# Function to start environment
start_environment() {
    local env="$1"
    local universal="$2"
    
    log_info "Starting $env environment..."
    
    local compose_file=$(get_compose_file "$env" "$universal")
    local env_file=$(get_env_file "$env")
    
    # Check if compose file exists
    if [ ! -f "$compose_file" ]; then
        log_error "Compose file not found: $compose_file"
        exit 1
    fi
    
    # Prepare volumes and fix permissions
    prepare_volumes "$env"
    
    # Change to environment directory
    cd "$(dirname "$compose_file")"
    
    # Start services
    if [ -f "$env_file" ]; then
        docker compose --env-file "$env_file" -f "$compose_file" up -d
    else
        docker compose -f "$compose_file" up -d
    fi
    
    log_success "$env environment started successfully"
    
    # Show access information
    show_access_info "$env"
}

# Function to show access information
show_access_info() {
    local env="$1"
    
    echo
    log_success "🎉 $env environment is ready!"
    echo
    
    case "$env" in
        development)
            echo "📊 Superset: http://localhost:8089 (admin/admin)"
            echo "🗄️ pgAdmin: http://localhost:5051 (dev@datastack.local/dev_admin_pass)"
            echo "🔗 REST API: http://localhost:3001"
            echo "📚 API Docs: http://localhost:8082"
            ;;
        staging)
            echo "📊 Superset: http://localhost:8090 (admin/admin)"
            echo "📈 Prometheus: http://localhost:9091"
            echo "📊 Grafana: http://localhost:3001 (admin/staging_grafana_password)"
            echo "🔗 REST API: http://localhost:3002"
            ;;
        production)
            echo "🌐 Main Portal: https://localhost"
            echo "📊 Superset: http://localhost:8091 (admin/admin)"
            echo "📈 Prometheus: http://localhost:9092"
            echo "📊 Grafana: http://localhost:3004 (admin/\${GRAFANA_PASSWORD})"
            echo "🔗 REST API: http://localhost:3003"
            ;;
    esac
    echo
}

# Function to stop environment
stop_environment() {
    local env="$1"
    local universal="$2"
    
    log_info "Stopping $env environment..."
    
    local compose_file=$(get_compose_file "$env" "$universal")
    
    if [ -f "$compose_file" ]; then
        cd "$(dirname "$compose_file")"
        docker compose -f "$compose_file" down
        log_success "$env environment stopped"
    else
        log_error "Compose file not found: $compose_file"
    fi
}

# Function to show status
show_status() {
    local env="$1"
    local universal="$2"
    
    log_info "Status of $env environment:"
    
    local compose_file=$(get_compose_file "$env" "$universal")
    
    if [ -f "$compose_file" ]; then
        cd "$(dirname "$compose_file")"
        docker compose -f "$compose_file" ps
    else
        log_error "Compose file not found: $compose_file"
    fi
}

# Function to show logs
show_logs() {
    local env="$1"
    local universal="$2"
    local service="$3"
    
    local compose_file=$(get_compose_file "$env" "$universal")
    
    if [ -f "$compose_file" ]; then
        cd "$(dirname "$compose_file")"
        if [ -n "$service" ]; then
            docker compose -f "$compose_file" logs -f "$service"
        else
            docker compose -f "$compose_file" logs -f
        fi
    else
        log_error "Compose file not found: $compose_file"
    fi
}

# Function to check health
check_health() {
    local env="$1"
    local universal="$2"
    
    log_info "Checking health of $env environment..."
    
    local compose_file=$(get_compose_file "$env" "$universal")
    
    if [ -f "$compose_file" ]; then
        cd "$(dirname "$compose_file")"
        
        # Check if services are running
        echo "Container Status:"
        docker compose -f "$compose_file" ps
        
        # Test specific endpoints
        case "$env" in
            development)
                echo
                log_info "Testing endpoints..."
                
                # Test database connection
                if docker exec postgres_db_dev pg_isready -U dev_admin >/dev/null 2>&1; then
                    log_success "PostgreSQL: Healthy"
                else
                    log_error "PostgreSQL: Unhealthy"
                fi
                
                # Test API
                if curl -s http://localhost:3001 >/dev/null 2>&1; then
                    log_success "REST API: Responding"
                else
                    log_warning "REST API: Not responding (may still be starting)"
                fi
                
                # Test Superset
                if curl -s http://localhost:8089 >/dev/null 2>&1; then
                    log_success "Superset: Responding"
                else
                    log_warning "Superset: Not responding (may still be starting)"
                fi
                ;;
        esac
    else
        log_error "Compose file not found: $compose_file"
    fi
}

# Function to clean environment
clean_environment() {
    local env="$1"
    local universal="$2"
    local force="$3"
    
    if [ "$force" != "true" ]; then
        echo
        log_warning "This will remove all containers, networks, and volumes for $env environment."
        read -p "Are you sure? (y/N): " -n 1 -r
        echo
        if [[ ! $REPLY =~ ^[Yy]$ ]]; then
            log_info "Operation cancelled"
            return 0
        fi
    fi
    
    log_info "Cleaning $env environment..."
    
    local compose_file=$(get_compose_file "$env" "$universal")
    
    if [ -f "$compose_file" ]; then
        cd "$(dirname "$compose_file")"
        docker compose -f "$compose_file" down -v --remove-orphans
        
        # Also clean up bind mount volumes
        local volumes_dir="$PROJECT_ROOT/volumes"
        if [ -d "$volumes_dir" ]; then
            sudo rm -rf "$volumes_dir/postgres_$env" "$volumes_dir/redis_$env" "$volumes_dir/superset_$env" "$volumes_dir/pgadmin_$env" 2>/dev/null || true
        fi
        
        log_success "$env environment cleaned"
    else
        log_error "Compose file not found: $compose_file"
    fi
}

# Function to build containers
build_containers() {
    local env="$1"
    local universal="$2"
    
    log_info "Building containers for $env environment..."
    
    local compose_file=$(get_compose_file "$env" "$universal")
    
    if [ -f "$compose_file" ]; then
        cd "$(dirname "$compose_file")"
        docker compose -f "$compose_file" build --no-cache
        log_success "Containers built successfully"
    else
        log_error "Compose file not found: $compose_file"
    fi
}

# Main function
main() {
    local env=""
    local command=""
    local universal="false"
    local force="false"
    local service=""
    
    # Parse arguments
    while [[ $# -gt 0 ]]; do
        case $1 in
            development|staging|production)
                env="$1"
                shift
                ;;
            start|stop|restart|status|logs|health|clean|fix-perms|build)
                command="$1"
                shift
                ;;
            --universal)
                universal="true"
                shift
                ;;
            --force)
                force="true"
                shift
                ;;
            -*)
                log_error "Unknown option: $1"
                show_usage
                exit 1
                ;;
            *)
                service="$1"
                shift
                ;;
        esac
    done
    
    # Validate required arguments
    if [ -z "$env" ] || [ -z "$command" ]; then
        show_usage
        exit 1
    fi
    
    # Check prerequisites
    check_prerequisites
    
    # Execute command
    case "$command" in
        start)
            start_environment "$env" "$universal"
            ;;
        stop)
            stop_environment "$env" "$universal"
            ;;
        restart)
            stop_environment "$env" "$universal"
            sleep 2
            start_environment "$env" "$universal"
            ;;
        status)
            show_status "$env" "$universal"
            ;;
        logs)
            show_logs "$env" "$universal" "$service"
            ;;
        health)
            check_health "$env" "$universal"
            ;;
        clean)
            clean_environment "$env" "$universal" "$force"
            ;;
        fix-perms)
            fix_permissions "$env"
            ;;
        build)
            build_containers "$env" "$universal"
            ;;
        *)
            log_error "Unknown command: $command"
            show_usage
            exit 1
            ;;
    esac
}

# Run main function
main "$@"