#!/bin/bash

# DataStack Project Structure and Configuration Validation
# This script validates the project without requiring Docker to be installed

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

echo -e "${BLUE}🚀 DataStack Project Structure Validation${NC}"
echo "=============================================="

VALIDATION_PASSED=true
ISSUES_FOUND=()

# Helper functions
log_info() { echo -e "${BLUE}[INFO]${NC} $1"; }
log_success() { echo -e "${GREEN}[SUCCESS]${NC} $1"; }
log_warning() { echo -e "${YELLOW}[WARNING]${NC} $1"; }
log_error() { echo -e "${RED}[ERROR]${NC} $1"; VALIDATION_PASSED=false; ISSUES_FOUND+=("$1"); }

# 1. Validate project structure
echo -e "\n${BLUE}1. Validating project structure...${NC}"

required_dirs=(
    "environments/development"
    "environments/staging" 
    "environments/production"
    "environments/shared/scripts"
    "environments/shared/configs"
    "docker-stacks/datastack-v2"
    "management-scripts"
    "docs"
)

for dir in "${required_dirs[@]}"; do
    if [[ -d "$dir" ]]; then
        log_success "Directory exists: $dir"
    else
        log_error "Missing directory: $dir"
    fi
done

# 2. Validate environment files
echo -e "\n${BLUE}2. Validating environment configuration files...${NC}"

env_files=(
    "environments/development/.env.dev"
    "environments/staging/.env.staging"
    "environments/production/.env.prod.template"
)

for file in "${env_files[@]}"; do
    if [[ -f "$file" ]]; then
        log_success "Environment file exists: $file"
    else
        log_error "Missing environment file: $file"
    fi
done

# 3. Validate Docker Compose files
echo -e "\n${BLUE}3. Validating Docker Compose files...${NC}"

compose_files=(
    "environments/development/docker-compose.dev.yml"
    "environments/staging/docker-compose.staging.yml" 
    "environments/production/docker-compose.prod.yml"
    "docker-stacks/datastack-v2/docker-compose.yml"
)

for file in "${compose_files[@]}"; do
    if [[ -f "$file" ]]; then
        log_success "Docker Compose file exists: $file"
        
        # Check for Docker Compose V2 compatibility (version field)
        if grep -q "version:" "$file"; then
            version=$(grep "version:" "$file" | head -1 | cut -d'"' -f2 | cut -d"'" -f2)
            if [[ "$version" =~ ^3\.[0-9]+$ ]]; then
                log_success "Compatible Docker Compose version: $version in $file"
            else
                log_warning "Docker Compose version may need update: $version in $file"
            fi
        fi
    else
        log_error "Missing Docker Compose file: $file"
    fi
done

# 4. Validate scripts
echo -e "\n${BLUE}4. Validating management scripts...${NC}"

scripts=(
    "environments/shared/scripts/manage-environments.sh"
    "environments/shared/scripts/backup-restore.sh"
    "management-scripts/setup.sh"
    "management-scripts/manage.sh"
)

for script in "${scripts[@]}"; do
    if [[ -f "$script" ]]; then
        if [[ -x "$script" ]]; then
            log_success "Script exists and is executable: $script"
        else
            log_warning "Script exists but not executable: $script (run: chmod +x $script)"
        fi
        
        # Check for Docker Compose V2 syntax
        if grep -q "docker-compose" "$script" 2>/dev/null; then
            log_error "Script contains legacy 'docker-compose' syntax: $script"
            log_info "  Should use 'docker compose' (V2) instead"
        else
            log_success "Script uses modern Docker Compose syntax: $script"
        fi
    else
        log_error "Missing script: $script"
    fi
done

# 5. Validate database initialization files
echo -e "\n${BLUE}5. Validating database initialization files...${NC}"

sql_files=(
    "environments/shared/configs/init-dev.sql"
    "environments/shared/configs/init-staging.sql"
    "environments/shared/configs/init-prod.sql"
)

for file in "${sql_files[@]}"; do
    if [[ -f "$file" ]]; then
        log_success "SQL initialization file exists: $file"
        
        # Check if file contains basic required elements
        if grep -q "CREATE SCHEMA.*api" "$file"; then
            log_success "  Contains API schema creation"
        else
            log_warning "  Missing API schema creation in $file"
        fi
        
        if grep -q "CREATE.*ROLE.*api_user" "$file"; then
            log_success "  Contains API user role creation"
        else
            log_warning "  Missing API user role in $file"
        fi
    else
        log_error "Missing SQL file: $file"
    fi
done

# 6. Validate Dockerfiles
echo -e "\n${BLUE}6. Validating Dockerfile configurations...${NC}"

dockerfiles=(
    "docker-stacks/datastack-v2/Dockerfile.superset"
    "docker-stacks/datastack-v2/Dockerfile.superset.universal"
)

for file in "${dockerfiles[@]}"; do
    if [[ -f "$file" ]]; then
        log_success "Dockerfile exists: $file"
    else
        log_error "Missing Dockerfile: $file"
    fi
done

# 7. Validate port configurations
echo -e "\n${BLUE}7. Validating port configurations consistency...${NC}"

# Check development ports
if [[ -f "environments/development/.env.dev" ]]; then
    dev_postgres_port=$(grep "POSTGRES_PORT" "environments/development/.env.dev" | cut -d'=' -f2)
    dev_superset_port=$(grep "SUPERSET_PORT" "environments/development/.env.dev" | cut -d'=' -f2)
    dev_api_port=$(grep "POSTGREST_PORT" "environments/development/.env.dev" | cut -d'=' -f2)
    
    log_info "Development ports - PostgreSQL: $dev_postgres_port, Superset: $dev_superset_port, API: $dev_api_port"
    
    # Check if ports match Docker Compose file
    if [[ -f "environments/development/docker-compose.dev.yml" ]]; then
        if grep -q "\"$dev_postgres_port:5432\"" "environments/development/docker-compose.dev.yml"; then
            log_success "PostgreSQL port matches between .env and docker-compose"
        else
            log_error "PostgreSQL port mismatch between .env ($dev_postgres_port) and docker-compose.dev.yml"
        fi
        
        if grep -q "\"$dev_superset_port:8088\"" "environments/development/docker-compose.dev.yml"; then
            log_success "Superset port matches between .env and docker-compose"
        else
            log_error "Superset port mismatch between .env ($dev_superset_port) and docker-compose.dev.yml"
        fi
    fi
fi

# 8. Validate documentation
echo -e "\n${BLUE}8. Validating documentation...${NC}"

doc_files=(
    "README.md"
    "docs/QUICK_START.md"
    "docs/DEPLOYMENT_GUIDE.md"
    "docs/API_REFERENCE.md"
    "docs/TROUBLESHOOTING_GUIDE.md"
)

for file in "${doc_files[@]}"; do
    if [[ -f "$file" ]]; then
        log_success "Documentation file exists: $file"
    else
        log_warning "Missing documentation: $file"
    fi
done

# Check README for Docker Compose V2 references
if [[ -f "README.md" ]]; then
    if grep -q "docker compose" "README.md"; then
        log_success "README uses modern Docker Compose syntax"
    else
        log_warning "README may need Docker Compose V2 syntax updates"
    fi
fi

# 9. Summary
echo -e "\n${BLUE}===========================================${NC}"
if [[ "$VALIDATION_PASSED" == "true" ]]; then
    log_success "🎉 Project structure validation PASSED!"
    echo -e "\n${GREEN}✅ Your DataStack project is properly configured${NC}"
    echo -e "${GREEN}✅ Ready for deployment when Docker is available${NC}"
else
    log_error "❌ Project structure validation FAILED!"
    echo -e "\n${RED}Issues found:${NC}"
    for issue in "${ISSUES_FOUND[@]}"; do
        echo -e "  - $issue"
    done
fi

echo -e "\n${BLUE}Next steps:${NC}"
echo "1. Fix any issues listed above"
echo "2. Install Docker if not already installed"
echo "3. Run: ./validate-docker-compose.sh (requires Docker)"
echo "4. Start development: ./environments/shared/scripts/manage-environments.sh development start"

exit $([[ "$VALIDATION_PASSED" == "true" ]] && echo 0 || echo 1)