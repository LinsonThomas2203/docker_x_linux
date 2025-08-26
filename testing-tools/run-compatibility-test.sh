#!/bin/bash

# Comprehensive Superset psycopg2 Compatibility Test Runner
# This script tests Dockerfile builds and psycopg2 installation across different systems

set -e

echo "🧪 Superset psycopg2 Compatibility Test Runner"
echo "=============================================="

# Check prerequisites
echo "📋 Checking prerequisites..."

# Check if Docker is running
if ! docker info >/dev/null 2>&1; then
    echo "❌ Docker is not running. Please start Docker and try again."
    exit 1
fi

echo "✅ Docker is running"

# Check Docker Compose
if docker compose version >/dev/null 2>&1; then
    echo "✅ Docker Compose V2 available"
elif docker-compose --version >/dev/null 2>&1; then
    echo "✅ Docker Compose (legacy) available"
else
    echo "❌ Docker Compose not found. Please install Docker Compose."
    exit 1
fi

# Check Python
if ! python3 --version >/dev/null 2>&1; then
    echo "❌ Python3 not found. Please install Python3."
    exit 1
fi

echo "✅ Python3 available"

# Create test directory
TEST_DIR="$(pwd)/compatibility-test-results"
mkdir -p "$TEST_DIR"

echo ""
echo "🚀 Starting compatibility tests..."
echo "Test results will be saved in: $TEST_DIR"
echo ""

# Run the Python test script
cd "$(dirname "$0")"
python3 test-psycopg2-compatibility.py

# Additional Docker-specific tests
echo ""
echo "🔧 Running additional Docker-specific tests..."

# Test 1: Multi-architecture build capability
echo "Testing multi-architecture build capability..."
if docker buildx version >/dev/null 2>&1; then
    echo "✅ Docker Buildx available for multi-arch builds"
    
    # Test ARM64 build capability
    echo "Testing ARM64 build simulation..."
    docker buildx create --name multiarch --use --bootstrap >/dev/null 2>&1 || true
    
    if docker buildx build --platform linux/arm64 --load -f docker-stacks/datastack-v2/Dockerfile.superset -t superset-test-arm64 docker-stacks/datastack-v2/ >/dev/null 2>&1; then
        echo "✅ ARM64 build successful"
        docker rmi superset-test-arm64 >/dev/null 2>&1 || true
    else
        echo "⚠️  ARM64 build may have issues (this is normal on some systems)"
    fi
    
    docker buildx rm multiarch >/dev/null 2>&1 || true
else
    echo "⚠️  Docker Buildx not available - multi-arch builds not supported"
fi

# Test 2: Memory and resource usage
echo ""
echo "Testing resource usage..."
if command -v docker stats >/dev/null 2>&1; then
    echo "📊 Docker stats available for resource monitoring"
else
    echo "⚠️  Docker stats not available"
fi

# Test 3: Network connectivity test
echo ""
echo "Testing network connectivity requirements..."
if docker run --rm alpine/curl:latest -s --connect-timeout 10 https://pypi.org/simple/psycopg2/ >/dev/null 2>&1; then
    echo "✅ PyPI connectivity test passed"
else
    echo "⚠️  PyPI connectivity test failed - may affect package installation"
fi

# Test 4: Validate existing docker-compose files
echo ""
echo "Validating existing docker-compose configurations..."

COMPOSE_FILES=(
    "environments/development/docker-compose.dev.yml"
    "environments/staging/docker-compose.staging.yml" 
    "environments/production/docker-compose.prod.yml"
)

for compose_file in "${COMPOSE_FILES[@]}"; do
    if [ -f "$compose_file" ]; then
        echo "Validating $compose_file..."
        if docker compose -f "$compose_file" config >/dev/null 2>&1; then
            echo "✅ $compose_file is valid"
        else
            echo "⚠️  $compose_file has configuration issues"
        fi
    else
        echo "⚠️  $compose_file not found"
    fi
done

# Test 5: Check for port conflicts
echo ""
echo "Checking for potential port conflicts..."

PORTS=(5433 5434 5435 8089 8090 8091 3001 3002 3003)
for port in "${PORTS[@]}"; do
    if netstat -tuln 2>/dev/null | grep -q ":$port "; then
        echo "⚠️  Port $port is already in use"
    fi
done

# Cleanup any test containers/images
echo ""
echo "🧹 Cleaning up test artifacts..."
docker rmi superset-test-basic superset-test-universal >/dev/null 2>&1 || true
docker image prune -f >/dev/null 2>&1 || true

echo ""
echo "✅ Compatibility tests completed!"
echo "📁 Results saved in: $TEST_DIR"
echo ""
echo "📋 Next steps:"
echo "1. Review the generated JSON report for detailed results"
echo "2. Check any warnings or failed tests above"
echo "3. Consider implementing the optimization recommendations"
echo "4. Test actual Superset deployment with: ./environments/shared/scripts/manage-environments.sh development start"