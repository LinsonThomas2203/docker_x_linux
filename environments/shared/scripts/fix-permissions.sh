#!/bin/bash

# Universal Permission Fix Script for DataStack Platform
# Handles storage permission issues across different Ubuntu systems

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

echo -e "${BLUE}🔧 DataStack Universal Permission Fix${NC}"
echo "================================================"

# Function to print colored output
log_info() { echo -e "${BLUE}ℹ️  $1${NC}"; }
log_success() { echo -e "${GREEN}✅ $1${NC}"; }
log_warning() { echo -e "${YELLOW}⚠️  $1${NC}"; }
log_error() { echo -e "${RED}❌ $1${NC}"; }

# Get script directory
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/../../.." && pwd)"

log_info "Project root: $PROJECT_ROOT"
log_info "Current user: $(whoami) (UID: $(id -u), GID: $(id -g))"

# Check if running as root and adapt accordingly
if [ "$EUID" -eq 0 ]; then
    log_warning "Running as root - using root-compatible permissions"
    ROOT_MODE="true"
    OWNER="root"
    GROUP="root"
else
    ROOT_MODE="false" 
    OWNER="$(whoami)"
    GROUP="$(id -gn)"
fi

# Function to create directory with proper permissions
create_safe_dir() {
    local dir="$1"
    local owner="${2:-$OWNER}"
    local group="${3:-$GROUP}"
    
    if [ ! -d "$dir" ]; then
        log_info "Creating directory: $dir"
        mkdir -p "$dir"
    fi
    
    log_info "Setting ownership for $dir to $owner:$group"
    chown -R "$owner:$group" "$dir" 2>/dev/null || true
    chmod -R 755 "$dir"
}

# Function to fix Docker volumes
fix_docker_volumes() {
    log_info "Fixing Docker volume permissions..."
    
    # Create local volume directories if they don't exist
    local volume_dirs=(
        "$PROJECT_ROOT/volumes/postgres_dev"
        "$PROJECT_ROOT/volumes/postgres_staging" 
        "$PROJECT_ROOT/volumes/postgres_prod"
        "$PROJECT_ROOT/volumes/redis_dev"
        "$PROJECT_ROOT/volumes/redis_staging"
        "$PROJECT_ROOT/volumes/redis_prod"
        "$PROJECT_ROOT/volumes/superset_dev"
        "$PROJECT_ROOT/volumes/superset_staging"
        "$PROJECT_ROOT/volumes/superset_prod"
        "$PROJECT_ROOT/volumes/pgadmin_dev"
        "$PROJECT_ROOT/volumes/pgadmin_staging"
        "$PROJECT_ROOT/volumes/pgadmin_prod"
        "$PROJECT_ROOT/volumes/grafana_data"
        "$PROJECT_ROOT/volumes/prometheus_data"
    )
    
    for dir in "${volume_dirs[@]}"; do
        create_safe_dir "$dir"
        
        # Set specific permissions for PostgreSQL data dirs
        if [[ "$dir" == *"postgres"* ]]; then
            chmod 700 "$dir"
        fi
    done
    
    log_success "Docker volumes prepared"
}

# Function to fix project permissions
fix_project_permissions() {
    log_info "Fixing project file permissions..."
    
    # Make all shell scripts executable
    find "$PROJECT_ROOT" -name "*.sh" -type f -exec chmod +x {} \; 2>/dev/null || true
    
    # Fix ownership of entire project
    chown -R "$OWNER:$GROUP" "$PROJECT_ROOT" 2>/dev/null || true
    
    # Set proper permissions for directories
    find "$PROJECT_ROOT" -type d -exec chmod 755 {} \; 2>/dev/null || true
    
    # Set proper permissions for files
    find "$PROJECT_ROOT" -type f -exec chmod 644 {} \; 2>/dev/null || true
    
    # Make scripts executable again
    find "$PROJECT_ROOT" -name "*.sh" -type f -exec chmod +x {} \; 2>/dev/null || true
    
    log_success "Project permissions fixed"
}

# Function to test permissions
test_permissions() {
    log_info "Testing permissions..."
    
    # Test directory creation
    local test_dir="$PROJECT_ROOT/volumes/permission_test"
    mkdir -p "$test_dir" 2>/dev/null || true
    echo "test" > "$test_dir/test.txt" 2>/dev/null || true
    
    if [ -f "$test_dir/test.txt" ]; then
        log_success "Write permissions working"
        rm -rf "$test_dir" 2>/dev/null || true
    else
        log_warning "Write permissions limited (normal in some environments)"
    fi
    
    # Test Docker access
    if docker ps >/dev/null 2>&1; then
        log_success "Docker access working"
    else
        log_warning "Docker access may need configuration"
    fi
}

# Main execution
main() {
    log_info "Starting universal permission fix..."
    
    # Run fixes
    fix_project_permissions
    fix_docker_volumes
    
    # Test everything
    test_permissions
    
    log_success "Universal permission fix completed!"
    echo
    log_info "Next steps:"
    echo "  1. Test development environment: ./environments/shared/scripts/manage-environments-universal.sh development start --universal"
    echo "  2. Check service status: ./environments/shared/scripts/manage-environments-universal.sh development status --universal"
    echo
}

# Run main function
main "$@"