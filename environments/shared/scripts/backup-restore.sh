#!/bin/bash

# DataStack Backup and Restore Management Script
# Handles backups across all environments with compression and retention

set -euo pipefail

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

# Configuration
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BASE_DIR="$(dirname "$SCRIPT_DIR")"
ENVIRONMENTS=("development" "staging" "production")
DEFAULT_RETENTION_DAYS=30

# Helper functions
log_info() { echo -e "${BLUE}[INFO]${NC} $1"; }
log_success() { echo -e "${GREEN}[SUCCESS]${NC} $1"; }
log_warning() { echo -e "${YELLOW}[WARNING]${NC} $1"; }
log_error() { echo -e "${RED}[ERROR]${NC} $1"; }

# Validate environment
validate_environment() {
    local env=$1
    if [[ ! " ${ENVIRONMENTS[@]} " =~ " ${env} " ]]; then
        log_error "Invalid environment: $env"
        log_info "Available environments: ${ENVIRONMENTS[*]}"
        exit 1
    fi
}

# Get database configuration for environment
get_db_config() {
    local env=$1
    local env_file="$BASE_DIR/$env/.env.$env"
    
    if [[ -f "$env_file" ]]; then
        source "$env_file"
        case $env in
            "development")
                DB_CONTAINER="postgres_db_dev"
                DB_USER="${POSTGRES_USER:-dev_admin}"
                DB_NAME="${POSTGRES_DB:-datastack_dev}"
                DB_PASSWORD="${POSTGRES_PASSWORD:-dev_password}"
                ;;
            "staging")
                DB_CONTAINER="postgres_db_staging"
                DB_USER="${POSTGRES_USER:-staging_admin}"
                DB_NAME="${POSTGRES_DB:-datastack_staging}"
                DB_PASSWORD="${POSTGRES_PASSWORD:-staging_secure_pass_2024}"
                ;;
            "production")
                DB_CONTAINER="postgres_db_prod"
                DB_USER="${POSTGRES_USER:-prod_admin}"
                DB_NAME="${POSTGRES_DB:-datastack_production}"
                DB_PASSWORD="${POSTGRES_PASSWORD}"
                ;;
        esac
    else
        log_error "Environment file not found: $env_file"
        exit 1
    fi
}

# Create backup
create_backup() {
    local env=$1
    local backup_type=${2:-"manual"}
    local timestamp=$(date +"%Y%m%d_%H%M%S")
    local backup_dir="$BASE_DIR/$env/backups"
    
    validate_environment "$env"
    get_db_config "$env"
    
    # Create backup directory
    mkdir -p "$backup_dir"
    
    # Check if container is running
    if ! docker ps | grep -q "$DB_CONTAINER"; then
        log_error "Database container $DB_CONTAINER is not running"
        log_info "Start the environment first: ./manage-environments.sh $env start"
        exit 1
    fi
    
    local backup_file="$backup_dir/${env}_${backup_type}_backup_${timestamp}.sql"
    local compressed_file="${backup_file}.gz"
    
    log_info "Creating backup for $env environment..."
    log_info "Database: $DB_NAME"
    log_info "Container: $DB_CONTAINER"
    
    # Create database dump
    if docker exec "$DB_CONTAINER" pg_dump \
        -U "$DB_USER" \
        -h localhost \
        -p 5432 \
        --verbose \
        --clean \
        --no-owner \
        --no-privileges \
        --format=plain \
        "$DB_NAME" > "$backup_file"; then
        
        log_success "Database dump created: $backup_file"
        
        # Compress backup
        if gzip "$backup_file"; then
            log_success "Backup compressed: $compressed_file"
            
            # Create metadata file
            local metadata_file="${compressed_file}.meta"
            cat > "$metadata_file" << EOF
{
    "environment": "$env",
    "backup_type": "$backup_type",
    "timestamp": "$timestamp",
    "database_name": "$DB_NAME",
    "database_user": "$DB_USER",
    "container_name": "$DB_CONTAINER",
    "backup_file": "$(basename "$compressed_file")",
    "file_size": "$(stat -c%s "$compressed_file" 2>/dev/null || stat -f%z "$compressed_file" 2>/dev/null || echo 'unknown')",
    "created_by": "$(whoami)",
    "hostname": "$(hostname)"
}
EOF
            log_success "Metadata created: $metadata_file"
            
        else
            log_error "Failed to compress backup"
            exit 1
        fi
    else
        log_error "Failed to create database dump"
        exit 1
    fi
}

# List backups
list_backups() {
    local env=${1:-"all"}
    
    if [[ "$env" == "all" ]]; then
        for environment in "${ENVIRONMENTS[@]}"; do
            list_backups "$environment"
        done
        return
    fi
    
    validate_environment "$env"
    local backup_dir="$BASE_DIR/$env/backups"
    
    if [[ ! -d "$backup_dir" ]]; then
        log_warning "No backup directory found for $env environment"
        return
    fi
    
    echo -e "\n${BLUE}=== $env Environment Backups ===${NC}"
    
    if ls "$backup_dir"/*.sql.gz 1> /dev/null 2>&1; then
        printf "%-30s %-15s %-20s %-10s\n" "BACKUP FILE" "TYPE" "DATE" "SIZE"
        printf "%-30s %-15s %-20s %-10s\n" "$(printf '%*s' 30 '' | tr ' ' '-')" "$(printf '%*s' 15 '' | tr ' ' '-')" "$(printf '%*s' 20 '' | tr ' ' '-')" "$(printf '%*s' 10 '' | tr ' ' '-')"
        
        for backup_file in "$backup_dir"/*.sql.gz; do
            local filename=$(basename "$backup_file")
            local size=$(ls -lh "$backup_file" | awk '{print $5}')
            local date=$(stat -c %y "$backup_file" 2>/dev/null | cut -d' ' -f1,2 | cut -d'.' -f1 || stat -f %Sm "$backup_file" 2>/dev/null | cut -d' ' -f1,2)
            
            # Extract backup type from filename
            local backup_type="manual"
            if [[ "$filename" =~ _auto_ ]]; then
                backup_type="auto"
            elif [[ "$filename" =~ _manual_ ]]; then
                backup_type="manual"
            fi
            
            printf "%-30s %-15s %-20s %-10s\n" "$filename" "$backup_type" "$date" "$size"
        done
    else
        log_info "No backups found for $env environment"
    fi
}

# Restore backup
restore_backup() {
    local env=$1
    local backup_file=$2
    local force=${3:-false}
    
    validate_environment "$env"
    get_db_config "$env"
    
    local backup_dir="$BASE_DIR/$env/backups"
    local full_path="$backup_dir/$backup_file"
    
    # Check if backup file exists
    if [[ ! -f "$full_path" ]]; then
        log_error "Backup file not found: $full_path"
        list_backups "$env"
        exit 1
    fi
    
    # Check if container is running
    if ! docker ps | grep -q "$DB_CONTAINER"; then
        log_error "Database container $DB_CONTAINER is not running"
        log_info "Start the environment first: ./manage-environments.sh $env start"
        exit 1
    fi
    
    # Warning for production
    if [[ "$env" == "production" && "$force" != "true" ]]; then
        log_warning "You are about to restore a backup to the PRODUCTION environment!"
        log_warning "This will OVERWRITE all existing data in the production database."
        echo -n "Type 'yes' to confirm: "
        read -r confirmation
        if [[ "$confirmation" != "yes" ]]; then
            log_info "Restore cancelled"
            exit 0
        fi
    fi
    
    log_info "Restoring backup for $env environment..."
    log_info "Backup file: $backup_file"
    log_info "Target database: $DB_NAME"
    
    # Create a backup before restore (except for development)
    if [[ "$env" != "development" ]]; then
        log_info "Creating safety backup before restore..."
        create_backup "$env" "pre_restore"
    fi
    
    # Restore from compressed backup
    if gunzip -c "$full_path" | docker exec -i "$DB_CONTAINER" psql \
        -U "$DB_USER" \
        -d "$DB_NAME" \
        --quiet; then
        
        log_success "Backup restored successfully"
        log_info "Database: $DB_NAME"
        log_info "Environment: $env"
        
        # Restart services to ensure clean state
        log_info "Restarting services..."
        "$SCRIPT_DIR/manage-environments.sh" "$env" restart
        
    else
        log_error "Failed to restore backup"
        if [[ "$env" != "development" ]]; then
            log_info "Consider restoring from the pre_restore backup if needed"
        fi
        exit 1
    fi
}

# Clean old backups
cleanup_backups() {
    local env=${1:-"all"}
    local retention_days=${2:-$DEFAULT_RETENTION_DAYS}
    
    if [[ "$env" == "all" ]]; then
        for environment in "${ENVIRONMENTS[@]}"; do
            cleanup_backups "$environment" "$retention_days"
        done
        return
    fi
    
    validate_environment "$env"
    local backup_dir="$BASE_DIR/$env/backups"
    
    if [[ ! -d "$backup_dir" ]]; then
        log_info "No backup directory found for $env environment"
        return
    fi
    
    log_info "Cleaning up backups older than $retention_days days for $env environment..."
    
    local deleted_count=0
    find "$backup_dir" -name "*.sql.gz" -type f -print0 | while IFS= read -r -d '' backup_file; do
        local file_age_days=$((($(date +%s) - $(stat -c %Y "$backup_file" 2>/dev/null || stat -f %m "$backup_file" 2>/dev/null)) / 86400))
        
        if [[ $file_age_days -gt $retention_days ]]; then
            log_info "Deleting old backup: $(basename "$backup_file") (${file_age_days} days old)"
            rm -f "$backup_file"
            rm -f "${backup_file}.meta" 2>/dev/null || true
            ((deleted_count++))
        fi
    done
    
    if [[ $deleted_count -gt 0 ]]; then
        log_success "Deleted $deleted_count old backup(s) from $env environment"
    else
        log_info "No old backups to clean up in $env environment"
    fi
}

# Show usage
show_usage() {
    echo "DataStack Backup and Restore Management"
    echo ""
    echo "Usage: $0 <command> [options]"
    echo ""
    echo "Commands:"
    echo "  backup <environment>              Create backup for environment"
    echo "  list [environment]               List backups (default: all environments)"
    echo "  restore <environment> <filename> Restore backup from file"
    echo "  cleanup [environment] [days]     Clean old backups (default: all envs, 30 days)"
    echo ""
    echo "Environments: development, staging, production"
    echo ""
    echo "Examples:"
    echo "  $0 backup development"
    echo "  $0 list staging"
    echo "  $0 restore production production_manual_backup_20240120_143022.sql.gz"
    echo "  $0 cleanup all 7"
}

# Main execution
main() {
    if [[ $# -lt 1 ]]; then
        show_usage
        exit 1
    fi
    
    local command=$1
    shift
    
    case $command in
        "backup")
            if [[ $# -lt 1 ]]; then
                log_error "Environment required for backup command"
                show_usage
                exit 1
            fi
            create_backup "$1"
            ;;
        "list")
            list_backups "${1:-all}"
            ;;
        "restore")
            if [[ $# -lt 2 ]]; then
                log_error "Environment and backup filename required for restore command"
                show_usage
                exit 1
            fi
            restore_backup "$1" "$2" "${3:-false}"
            ;;
        "cleanup")
            cleanup_backups "${1:-all}" "${2:-$DEFAULT_RETENTION_DAYS}"
            ;;
        "help"|"-h"|"--help")
            show_usage
            ;;
        *)
            log_error "Unknown command: $command"
            show_usage
            exit 1
            ;;
    esac
}

# Run main function with all arguments
main "$@"