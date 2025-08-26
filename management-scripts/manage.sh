#!/bin/bash

# Color codes for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Function to display usage
show_usage() {
    echo "🛠️  Docker Data Stack Management"
    echo "================================"
    echo ""
    echo "Usage: $0 [command]"
    echo ""
    echo "Available commands:"
    echo "  start          Start all services"
    echo "  stop           Stop all services"
    echo "  restart        Restart all services"
    echo "  status         Show service status"
    echo "  logs [service] Show logs for all services or specific service"
    echo "  health         Run health checks"
    echo "  monitor        Real-time resource monitoring"
    echo "  backup         Create database backup"
    echo "  restore [file] Restore from backup file"
    echo "  shell [service] Open shell in container"
    echo "  sql            Open PostgreSQL command line"
    echo "  config         Show current configuration"
    echo "  update         Update services to latest versions"
    echo "  clean          Clean up Docker resources"
    echo "  reset          Reset everything (nuclear option)"
    echo ""
}

# Function to start services
start_services() {
    # Navigate to docker-compose directory
    cd "$(dirname "$0")/../docker-stacks/datastack-v2" || {
        echo -e "${RED}❌ Cannot find docker-compose.yml directory${NC}"
        return 1
    }
    
    echo -e "${BLUE}🚀 Starting Docker Data Stack...${NC}"
    docker compose up -d
    echo -e "${GREEN}✅ Services started${NC}"
    echo ""
    show_service_urls
}

# Function to stop services
stop_services() {
    echo -e "${BLUE}🛑 Stopping Docker Data Stack...${NC}"
    docker compose down
    echo -e "${GREEN}✅ Services stopped${NC}"
}

# Function to restart services
restart_services() {
    echo -e "${BLUE}🔄 Restarting Docker Data Stack...${NC}"
    docker compose restart
    echo -e "${GREEN}✅ Services restarted${NC}"
    echo ""
    show_service_urls
}

# Function to show status
show_status() {
    echo -e "${BLUE}📊 Service Status${NC}"
    echo "=================="
    docker compose ps
}

# Function to show service URLs
show_service_urls() {
    echo -e "${BLUE}🌐 Service URLs:${NC}"
    echo -e "  • pgAdmin:      ${GREEN}http://localhost:5050${NC}"
    echo -e "  • Superset:     ${GREEN}http://localhost:8088${NC}"
    echo -e "  • PostgREST:    ${GREEN}http://localhost:3000${NC}"
    echo -e "  • Swagger UI:   ${GREEN}http://localhost:8081${NC}"
    echo -e "  • PostgreSQL:   ${GREEN}localhost:5432${NC}"
}

# Function to show logs
show_logs() {
    if [ -n "$1" ]; then
        echo -e "${BLUE}📋 Logs for $1:${NC}"
        docker compose logs -f "$1"
    else
        echo -e "${BLUE}📋 All service logs:${NC}"
        docker compose logs -f
    fi
}

# Function to run health checks
health_check() {
    echo -e "${BLUE}🏥 Running Health Checks${NC}"
    echo "=========================="
    
    # Check PostgreSQL
    if docker exec postgres_db pg_isready -U admin >/dev/null 2>&1; then
        echo -e "PostgreSQL:    ${GREEN}✅ Healthy${NC}"
    else
        echo -e "PostgreSQL:    ${RED}❌ Unhealthy${NC}"
    fi
    
    # Check PostgREST API
    if curl -s http://localhost:3000/ >/dev/null 2>&1; then
        echo -e "PostgREST API: ${GREEN}✅ Healthy${NC}"
    else
        echo -e "PostgREST API: ${RED}❌ Unhealthy${NC}"
    fi
    
    # Check Superset
    if curl -s http://localhost:8088/health >/dev/null 2>&1; then
        echo -e "Superset:      ${GREEN}✅ Healthy${NC}"
    else
        echo -e "Superset:      ${RED}❌ Unhealthy${NC}"
    fi
    
    # Check pgAdmin
    if curl -s http://localhost:5050/ >/dev/null 2>&1; then
        echo -e "pgAdmin:       ${GREEN}✅ Healthy${NC}"
    else
        echo -e "pgAdmin:       ${RED}❌ Unhealthy${NC}"
    fi
}

# Function to monitor resources
monitor_resources() {
    echo -e "${BLUE}📊 Real-time Resource Monitoring${NC}"
    echo "Press Ctrl+C to stop"
    echo "=================================="
    docker stats
}

# Function to backup database
backup_database() {
    echo -e "${BLUE}💾 Creating database backup...${NC}"
    
    # Create backups directory if it doesn't exist
    mkdir -p backups
    
    # Generate backup filename with timestamp
    timestamp=$(date +"%Y%m%d_%H%M%S")
    backup_file="backups/datastack_backup_${timestamp}.sql.gz"
    
    # Create compressed backup
    docker exec postgres_db pg_dump -U admin postgres | gzip > "$backup_file"
    
    if [ $? -eq 0 ]; then
        echo -e "${GREEN}✅ Backup created: $backup_file${NC}"
        
        # Show backup size
        size=$(ls -lh "$backup_file" | awk '{print $5}')
        echo -e "Backup size: $size"
        
        # Clean up old backups (keep last 10)
        cd backups
        ls -t datastack_backup_*.sql.gz | tail -n +11 | xargs -r rm
        cd ..
        
        echo -e "${BLUE}📁 Backup directory contents:${NC}"
        ls -lah backups/
    else
        echo -e "${RED}❌ Backup failed${NC}"
    fi
}

# Function to restore database
restore_database() {
    if [ -z "$1" ]; then
        echo -e "${RED}❌ Please specify backup file${NC}"
        echo "Usage: $0 restore <backup_file>"
        return 1
    fi
    
    if [ ! -f "$1" ]; then
        echo -e "${RED}❌ Backup file not found: $1${NC}"
        return 1
    fi
    
    echo -e "${BLUE}🔄 Restoring database from $1...${NC}"
    echo -e "${YELLOW}⚠️  This will overwrite existing data. Continue? (y/N)${NC}"
    read -r confirmation
    
    if [ "$confirmation" = "y" ] || [ "$confirmation" = "Y" ]; then
        # Drop and recreate database
        docker exec postgres_db psql -U admin -c "DROP DATABASE IF EXISTS postgres;"
        docker exec postgres_db psql -U admin -c "CREATE DATABASE postgres;"
        
        # Restore from backup
        gunzip < "$1" | docker exec -i postgres_db psql -U admin postgres
        
        if [ $? -eq 0 ]; then
            echo -e "${GREEN}✅ Database restored successfully${NC}"
            echo -e "${BLUE}🔄 Restarting services to apply changes...${NC}"
            restart_services
        else
            echo -e "${RED}❌ Restore failed${NC}"
        fi
    else
        echo -e "${YELLOW}❌ Restore cancelled${NC}"
    fi
}

# Function to open shell in container
open_shell() {
    if [ -z "$1" ]; then
        echo -e "${BLUE}📦 Available containers:${NC}"
        docker compose ps --format "table {{.Name}}\t{{.Status}}"
        echo ""
        echo "Usage: $0 shell <container_name>"
        return 1
    fi
    
    echo -e "${BLUE}🖥️  Opening shell in $1...${NC}"
    docker exec -it "$1" /bin/bash 2>/dev/null || docker exec -it "$1" /bin/sh
}

# Function to open PostgreSQL command line
open_sql() {
    echo -e "${BLUE}🐘 Opening PostgreSQL command line...${NC}"
    docker exec -it postgres_db psql -U admin postgres
}

# Function to show configuration
show_config() {
    echo -e "${BLUE}⚙️  Current Configuration${NC}"
    echo "=========================="
    echo ""
    echo -e "${YELLOW}Docker Compose Services:${NC}"
    docker compose config --services
    echo ""
    echo -e "${YELLOW}Environment Variables:${NC}"
    docker compose config | grep -A 20 "environment:" || echo "No environment variables found"
    echo ""
    echo -e "${YELLOW}Port Mappings:${NC}"
    docker compose config | grep -A 2 "ports:" || echo "No port mappings found"
}

# Function to update services
update_services() {
    echo -e "${BLUE}🔄 Updating services to latest versions...${NC}"
    echo -e "${YELLOW}⚠️  This will pull latest images and restart services. Continue? (y/N)${NC}"
    read -r confirmation
    
    if [ "$confirmation" = "y" ] || [ "$confirmation" = "Y" ]; then
        docker compose pull
        docker compose up -d --force-recreate
        echo -e "${GREEN}✅ Services updated${NC}"
    else
        echo -e "${YELLOW}❌ Update cancelled${NC}"
    fi
}

# Function to clean up Docker resources
clean_resources() {
    echo -e "${BLUE}🧹 Cleaning up Docker resources...${NC}"
    
    echo "Removing unused containers..."
    docker container prune -f
    
    echo "Removing unused images..."
    docker image prune -f
    
    echo "Removing unused networks..."
    docker network prune -f
    
    echo "Removing unused volumes..."
    docker volume prune -f
    
    echo -e "${GREEN}✅ Cleanup completed${NC}"
    
    echo -e "${BLUE}📊 Current disk usage:${NC}"
    docker system df
}

# Function to reset everything
reset_stack() {
    echo -e "${RED}💥 NUCLEAR OPTION - This will destroy ALL data!${NC}"
    echo -e "${YELLOW}⚠️  Are you absolutely sure? Type 'RESET' to confirm:${NC}"
    read -r confirmation
    
    if [ "$confirmation" = "RESET" ]; then
        echo -e "${BLUE}🗑️  Destroying everything...${NC}"
        
        # Stop and remove containers
        docker compose down -v --remove-orphans
        
        # Remove images
        docker compose down --rmi all --remove-orphans 2>/dev/null || true
        
        # Clean up everything
        clean_resources
        
        echo -e "${GREEN}✅ Stack reset completed${NC}"
        echo -e "${BLUE}💡 Run './setup.sh' to reinstall${NC}"
    else
        echo -e "${YELLOW}❌ Reset cancelled${NC}"
    fi
}

# Main script logic
case "$1" in
    "start")
        start_services
        ;;
    "stop")
        stop_services
        ;;
    "restart")
        restart_services
        ;;
    "status")
        show_status
        ;;
    "logs")
        show_logs "$2"
        ;;
    "health")
        health_check
        ;;
    "monitor")
        monitor_resources
        ;;
    "backup")
        backup_database
        ;;
    "restore")
        restore_database "$2"
        ;;
    "shell")
        open_shell "$2"
        ;;
    "sql")
        open_sql
        ;;
    "config")
        show_config
        ;;
    "update")
        update_services
        ;;
    "clean")
        clean_resources
        ;;
    "reset")
        reset_stack
        ;;
    *)
        show_usage
        ;;
esac