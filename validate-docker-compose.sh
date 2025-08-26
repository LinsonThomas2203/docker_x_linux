#!/bin/bash

# Docker Compose V2 Compatibility Validation Script
# This script ensures your system is compatible with the DataStack platform

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

echo -e "${BLUE}🚀 DataStack Docker Compose V2 Compatibility Check${NC}"
echo "=================================================="

# Check Docker installation
echo -e "\n${BLUE}1. Checking Docker installation...${NC}"
if command -v docker &> /dev/null; then
    DOCKER_VERSION=$(docker --version)
    echo -e "   ✅ Docker found: ${GREEN}$DOCKER_VERSION${NC}"
else
    echo -e "   ❌ ${RED}Docker not found${NC}"
    echo -e "   📋 Install Docker: https://docs.docker.com/get-docker/"
    exit 1
fi

# Check Docker service status
echo -e "\n${BLUE}2. Checking Docker service status...${NC}"
if docker info &> /dev/null; then
    echo -e "   ✅ ${GREEN}Docker service is running${NC}"
else
    echo -e "   ❌ ${RED}Docker service is not running${NC}"
    echo -e "   📋 Start Docker service or Docker Desktop"
    exit 1
fi

# Check Docker Compose V2 (plugin)
echo -e "\n${BLUE}3. Checking Docker Compose V2 plugin...${NC}"
if docker compose version &> /dev/null; then
    COMPOSE_VERSION=$(docker compose version --short 2>/dev/null || docker compose version 2>/dev/null | head -1)
    echo -e "   ✅ Docker Compose V2 found: ${GREEN}$COMPOSE_VERSION${NC}"
else
    echo -e "   ❌ ${RED}Docker Compose V2 plugin not found${NC}"
    echo -e "   📋 Enable Docker Compose V2 in Docker Desktop settings"
    echo -e "   📋 Or install manually: https://docs.docker.com/compose/install/"
    exit 1
fi

# Check for old docker-compose binary (should not be used)
echo -e "\n${BLUE}4. Checking for legacy docker-compose binary...${NC}"
if command -v docker-compose &> /dev/null; then
    LEGACY_VERSION=$(docker-compose --version 2>/dev/null || echo "unknown")
    echo -e "   ⚠️  ${YELLOW}Legacy docker-compose found: $LEGACY_VERSION${NC}"
    echo -e "   📋 This project uses 'docker compose' (V2 plugin) not 'docker-compose' (legacy)"
    echo -e "   📋 The legacy binary will be ignored in favor of the V2 plugin"
else
    echo -e "   ✅ ${GREEN}No legacy docker-compose binary found (good)${NC}"
fi

# Test basic Docker Compose functionality
echo -e "\n${BLUE}5. Testing Docker Compose V2 functionality...${NC}"
TEST_DIR="/tmp/datastack_test_$$"
mkdir -p "$TEST_DIR"
cat > "$TEST_DIR/docker-compose.yml" << 'EOF'
version: "3.8"
services:
  test:
    image: hello-world
    container_name: datastack_test_container
EOF

cd "$TEST_DIR"
if docker compose config &> /dev/null; then
    echo -e "   ✅ ${GREEN}Docker Compose V2 config validation works${NC}"
else
    echo -e "   ❌ ${RED}Docker Compose V2 config validation failed${NC}"
    rm -rf "$TEST_DIR"
    exit 1
fi

# Clean up test files
rm -rf "$TEST_DIR"

# Check system requirements
echo -e "\n${BLUE}6. Checking system requirements...${NC}"

# Check available memory
if command -v free &> /dev/null; then
    MEMORY_GB=$(free -g | awk '/^Mem:/{print $2}')
    if [ "$MEMORY_GB" -ge 8 ]; then
        echo -e "   ✅ ${GREEN}Memory: ${MEMORY_GB}GB (recommended: 8GB+)${NC}"
    else
        echo -e "   ⚠️  ${YELLOW}Memory: ${MEMORY_GB}GB (recommended: 8GB+)${NC}"
        echo -e "   📋 Consider closing other applications for better performance"
    fi
elif command -v sysctl &> /dev/null; then
    # macOS
    MEMORY_BYTES=$(sysctl -n hw.memsize 2>/dev/null || echo "0")
    MEMORY_GB=$((MEMORY_BYTES / 1024 / 1024 / 1024))
    if [ "$MEMORY_GB" -ge 8 ]; then
        echo -e "   ✅ ${GREEN}Memory: ${MEMORY_GB}GB (recommended: 8GB+)${NC}"
    else
        echo -e "   ⚠️  ${YELLOW}Memory: ${MEMORY_GB}GB (recommended: 8GB+)${NC}"
        echo -e "   📋 Consider closing other applications for better performance"
    fi
else
    echo -e "   ℹ️  ${BLUE}Memory check not available on this system${NC}"
fi

# Check available disk space
DISK_SPACE=$(df -BG . 2>/dev/null | tail -1 | awk '{print $4}' | sed 's/G//' || echo "unknown")
if [ "$DISK_SPACE" != "unknown" ] && [ "$DISK_SPACE" -ge 50 ]; then
    echo -e "   ✅ ${GREEN}Disk space: ${DISK_SPACE}GB available (recommended: 50GB+)${NC}"
elif [ "$DISK_SPACE" != "unknown" ]; then
    echo -e "   ⚠️  ${YELLOW}Disk space: ${DISK_SPACE}GB available (recommended: 50GB+)${NC}"
    echo -e "   📋 Free up disk space for optimal performance"
else
    echo -e "   ℹ️  ${BLUE}Disk space check not available${NC}"
fi

# Final summary
echo -e "\n${GREEN}✅ Compatibility Check Complete!${NC}"
echo "=================================="
echo -e "${GREEN}✅ Docker: Ready${NC}"
echo -e "${GREEN}✅ Docker Compose V2: Ready${NC}"
echo -e "${GREEN}✅ System Requirements: Checked${NC}"

echo -e "\n${BLUE}🎉 Your system is ready for DataStack deployment!${NC}"
echo -e "\n${BLUE}Next steps:${NC}"
echo "1. Make scripts executable:"
echo "   chmod +x environments/shared/scripts/manage-environments.sh"
echo ""
echo "2. Start development environment:"
echo "   ./environments/shared/scripts/manage-environments.sh development start"
echo ""
echo "3. Access your services:"
echo "   📊 Superset: http://localhost:8089"
echo "   🗄️ pgAdmin: http://localhost:5051"
echo "   🔗 API: http://localhost:3001"