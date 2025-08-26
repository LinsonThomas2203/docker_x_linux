#!/bin/bash

# Comprehensive Superset Docker and psycopg2 Testing Suite
# Tests Dockerfile builds, psycopg2 installation, and system compatibility

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Logging functions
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

# Test results
TESTS_PASSED=0
TESTS_FAILED=0
TEST_RESULTS=()

add_test_result() {
    local status="$1"
    local test_name="$2"
    local details="$3"
    
    if [ "$status" = "PASS" ]; then
        TESTS_PASSED=$((TESTS_PASSED + 1))
        log_success "$test_name"
    else
        TESTS_FAILED=$((TESTS_FAILED + 1))
        log_error "$test_name - $details"
    fi
    
    TEST_RESULTS+=("$status: $test_name - $details")
}

# Check if Docker is available and running
check_docker() {
    log_info "Checking Docker availability..."
    
    if ! command -v docker &> /dev/null; then
        add_test_result "FAIL" "Docker Installation" "Docker command not found"
        return 1
    fi
    
    if ! docker info &> /dev/null; then
        add_test_result "FAIL" "Docker Service" "Docker daemon not running"
        return 1
    fi
    
    # Check Docker Compose
    if docker compose version &> /dev/null; then
        add_test_result "PASS" "Docker Compose V2" "Available"
    elif docker-compose --version &> /dev/null; then
        add_test_result "PASS" "Docker Compose Legacy" "Available"
    else
        add_test_result "FAIL" "Docker Compose" "Not available"
        return 1
    fi
    
    add_test_result "PASS" "Docker Service" "Running and accessible"
    return 0
}

# Test Dockerfile builds
test_dockerfile_builds() {
    log_info "Testing Dockerfile builds..."
    
    # Test basic Dockerfile
    if [ -f "docker-stacks/datastack-v2/Dockerfile.superset" ]; then
        log_info "Building basic Superset Dockerfile..."
        if docker build -f docker-stacks/datastack-v2/Dockerfile.superset \
                       -t superset-test-basic \
                       docker-stacks/datastack-v2/ &> build-basic.log; then
            add_test_result "PASS" "Basic Dockerfile Build" "Successful"
            
            # Test psycopg2 import
            if docker run --rm superset-test-basic python -c "import psycopg2; print('psycopg2 version:', psycopg2.__version__)" &> /dev/null; then
                add_test_result "PASS" "Basic Dockerfile psycopg2" "Import successful"
            else
                add_test_result "FAIL" "Basic Dockerfile psycopg2" "Import failed"
            fi
        else
            add_test_result "FAIL" "Basic Dockerfile Build" "Build failed - see build-basic.log"
        fi
    else
        add_test_result "FAIL" "Basic Dockerfile" "File not found"
    fi
    
    # Test universal Dockerfile
    if [ -f "docker-stacks/datastack-v2/Dockerfile.superset.universal" ]; then
        log_info "Building universal Superset Dockerfile..."
        if docker build -f docker-stacks/datastack-v2/Dockerfile.superset.universal \
                       -t superset-test-universal \
                       docker-stacks/datastack-v2/ &> build-universal.log; then
            add_test_result "PASS" "Universal Dockerfile Build" "Successful"
            
            # Test multiple components
            if docker run --rm superset-test-universal python -c "import psycopg2; print('psycopg2 OK')" &> /dev/null; then
                add_test_result "PASS" "Universal Dockerfile psycopg2" "Import successful"
            else
                add_test_result "FAIL" "Universal Dockerfile psycopg2" "Import failed"
            fi
            
            if docker run --rm superset-test-universal which psql &> /dev/null; then
                add_test_result "PASS" "Universal Dockerfile PostgreSQL client" "Available"
            else
                add_test_result "FAIL" "Universal Dockerfile PostgreSQL client" "Not available"
            fi
        else
            add_test_result "FAIL" "Universal Dockerfile Build" "Build failed - see build-universal.log"
        fi
    else
        add_test_result "FAIL" "Universal Dockerfile" "File not found"
    fi
    
    # Test optimized Dockerfiles if they exist
    if [ -f "docker-stacks/datastack-v2/Dockerfile.superset.optimized" ]; then
        log_info "Building optimized Superset Dockerfile..."
        if docker build -f docker-stacks/datastack-v2/Dockerfile.superset.optimized \
                       -t superset-test-optimized \
                       docker-stacks/datastack-v2/ &> build-optimized.log; then
            add_test_result "PASS" "Optimized Dockerfile Build" "Successful"
        else
            add_test_result "FAIL" "Optimized Dockerfile Build" "Build failed - see build-optimized.log"
        fi
    fi
}

# Test database connectivity
test_database_connectivity() {
    log_info "Testing database connectivity..."
    
    # Start a temporary PostgreSQL container
    log_info "Starting temporary PostgreSQL container..."
    if docker run -d --name test-postgres \
                  -e POSTGRES_PASSWORD=testpass \
                  -e POSTGRES_USER=testuser \
                  -e POSTGRES_DB=testdb \
                  -p 5439:5432 \
                  postgres:13 &> /dev/null; then
        
        add_test_result "PASS" "Test Database Startup" "PostgreSQL container started"
        
        # Wait for database to be ready
        sleep 10
        
        # Test connectivity with different Superset images
        for image in superset-test-basic superset-test-universal superset-test-optimized; do
            if docker image inspect "$image" &> /dev/null; then
                log_info "Testing database connectivity with $image..."
                
                # Create connection test script
                cat > test_connection.py << 'EOF'
import psycopg2
import sys
import time

try:
    # Wait a bit for database
    time.sleep(5)
    
    conn = psycopg2.connect(
        host="host.docker.internal",
        port=5439,
        database="testdb",
        user="testuser",
        password="testpass"
    )
    
    cursor = conn.cursor()
    cursor.execute("SELECT version();")
    version = cursor.fetchone()[0]
    
    print(f"Connection successful to: {version}")
    cursor.close()
    conn.close()
    
except Exception as e:
    print(f"Connection failed: {e}")
    sys.exit(1)
EOF
                
                if docker run --rm \
                              --add-host host.docker.internal:host-gateway \
                              -v "$(pwd)/test_connection.py:/test_connection.py" \
                              "$image" python /test_connection.py &> /dev/null; then
                    add_test_result "PASS" "$image Database Connection" "Successful"
                else
                    add_test_result "FAIL" "$image Database Connection" "Failed"
                fi
            fi
        done
        
        # Cleanup
        rm -f test_connection.py
        docker stop test-postgres &> /dev/null
        docker rm test-postgres &> /dev/null
        
    else
        add_test_result "FAIL" "Test Database Startup" "Failed to start PostgreSQL container"
    fi
}

# Test docker-compose configurations
test_docker_compose_configs() {
    log_info "Testing docker-compose configurations..."
    
    local compose_files=(
        "environments/development/docker-compose.dev.yml"
        "environments/staging/docker-compose.staging.yml"
        "environments/production/docker-compose.prod.yml"
    )
    
    for compose_file in "${compose_files[@]}"; do
        if [ -f "$compose_file" ]; then
            log_info "Validating $compose_file..."
            if docker compose -f "$compose_file" config &> /dev/null; then
                add_test_result "PASS" "Docker Compose Config $(basename $compose_file)" "Valid"
            else
                add_test_result "FAIL" "Docker Compose Config $(basename $compose_file)" "Invalid syntax"
            fi
        else
            add_test_result "FAIL" "Docker Compose Config $(basename $compose_file)" "File not found"
        fi
    done
}

# Test multi-architecture builds
test_multi_arch_builds() {
    log_info "Testing multi-architecture build capability..."
    
    if docker buildx version &> /dev/null; then
        add_test_result "PASS" "Docker Buildx" "Available for multi-arch builds"
        
        # Create and use buildx builder
        docker buildx create --name multiarch --use --bootstrap &> /dev/null || true
        
        # Test ARM64 build simulation
        if [ -f "docker-stacks/datastack-v2/Dockerfile.superset.optimized" ]; then
            log_info "Testing ARM64 compatibility build..."
            if timeout 300 docker buildx build \
                               --platform linux/arm64 \
                               --load \
                               -f docker-stacks/datastack-v2/Dockerfile.superset.optimized \
                               -t superset-test-arm64 \
                               docker-stacks/datastack-v2/ &> build-arm64.log; then
                add_test_result "PASS" "ARM64 Build Test" "Successful"
                docker rmi superset-test-arm64 &> /dev/null || true
            else
                add_test_result "FAIL" "ARM64 Build Test" "Failed - see build-arm64.log"
            fi
        fi
        
        # Cleanup buildx builder
        docker buildx rm multiarch &> /dev/null || true
    else
        add_test_result "FAIL" "Docker Buildx" "Not available"
    fi
}

# Generate comprehensive report
generate_report() {
    local report_file="superset_test_report_$(date +%Y%m%d_%H%M%S).md"
    
    cat > "$report_file" << EOF
# Superset Docker and psycopg2 Compatibility Test Report

**Generated:** $(date)
**System:** $(uname -a)
**Docker Version:** $(docker --version 2>/dev/null || echo "Not available")

## Test Summary

- **Total Tests:** $((TESTS_PASSED + TESTS_FAILED))
- **Passed:** $TESTS_PASSED ✅
- **Failed:** $TESTS_FAILED ❌
- **Success Rate:** $(echo "scale=1; $TESTS_PASSED * 100 / ($TESTS_PASSED + $TESTS_FAILED)" | bc)%

## Test Results

EOF
    
    for result in "${TEST_RESULTS[@]}"; do
        local status=$(echo "$result" | cut -d: -f1)
        local details=$(echo "$result" | cut -d: -f2-)
        
        if [ "$status" = "PASS" ]; then
            echo "- ✅ $details" >> "$report_file"
        else
            echo "- ❌ $details" >> "$report_file"
        fi
    done
    
    cat >> "$report_file" << EOF

## Available Dockerfiles

EOF
    
    for dockerfile in docker-stacks/datastack-v2/Dockerfile.superset*; do
        if [ -f "$dockerfile" ]; then
            echo "- \`$(basename "$dockerfile")\`" >> "$report_file"
        fi
    done
    
    cat >> "$report_file" << EOF

## Recommendations

### For Development
- Use \`Dockerfile.superset.optimized\` for better compatibility
- Ensure Docker has at least 4GB memory allocated
- Use \`psycopg2-binary\` for faster builds

### For Production
- Use \`Dockerfile.superset.universal.optimized\` for maximum compatibility
- Enable health checks in docker-compose
- Consider multi-stage builds for smaller images

### For ARM64 Systems (Apple Silicon)
- Use the universal Dockerfile with ARM64 optimizations
- Test builds with \`--platform linux/arm64\`
- Consider using native ARM64 base images when available

## Next Steps

1. Review failed tests and address any issues
2. Test actual Superset deployment with your preferred environment
3. Monitor resource usage during operation
4. Set up automated testing for your specific use case

EOF
    
    echo "$report_file"
}

# Cleanup function
cleanup() {
    log_info "Cleaning up test artifacts..."
    
    # Remove test images
    for image in superset-test-basic superset-test-universal superset-test-optimized superset-test-arm64; do
        docker rmi "$image" &> /dev/null || true
    done
    
    # Remove test containers
    docker rm -f test-postgres &> /dev/null || true
    
    # Clean up build logs that are too large
    for log_file in build-*.log; do
        if [ -f "$log_file" ] && [ $(wc -c < "$log_file") -gt 1000000 ]; then
            tail -n 100 "$log_file" > "${log_file}.summary"
            rm "$log_file"
        fi
    done
}

# Main execution
main() {
    echo "🧪 Comprehensive Superset Docker and psycopg2 Testing Suite"
    echo "=========================================================="
    
    # Always run system compatibility test
    log_info "Running system compatibility analysis..."
    if [ -f "psycopg2-system-compatibility-test.py" ]; then
        python3 psycopg2-system-compatibility-test.py
    fi
    
    # Run Dockerfile validation
    log_info "Running Dockerfile validation..."
    if [ -f "validate-dockerfiles.py" ]; then
        python3 validate-dockerfiles.py
    fi
    
    # Check if Docker tests can be run
    if check_docker; then
        log_info "Docker is available - running comprehensive Docker tests..."
        
        test_dockerfile_builds
        test_database_connectivity
        test_docker_compose_configs
        test_multi_arch_builds
    else
        log_warning "Docker is not available - skipping Docker-specific tests"
        log_info "To run Docker tests, ensure Docker is installed and running"
    fi
    
    # Generate final report
    log_info "Generating comprehensive test report..."
    local report_file=$(generate_report)
    
    # Cleanup
    cleanup
    
    # Final summary
    echo
    echo "=========================================================="
    echo "🎉 TESTING COMPLETED"
    echo "=========================================================="
    echo "📊 Tests Passed: $TESTS_PASSED"
    echo "❌ Tests Failed: $TESTS_FAILED"
    echo "📄 Report saved to: $report_file"
    echo
    
    if [ $TESTS_FAILED -eq 0 ]; then
        log_success "All tests passed! Your Superset setup is ready for deployment."
        echo "✅ You can now safely run: ./environments/shared/scripts/manage-environments.sh development start"
    else
        log_warning "$TESTS_FAILED tests failed. Please review the issues above."
        echo "💡 Check the detailed report and logs for troubleshooting guidance."
    fi
    
    echo
    echo "🚀 Ready to deploy Superset? Run:"
    echo "   ./environments/shared/scripts/manage-environments.sh development start"
    echo
}

# Set trap for cleanup
trap cleanup EXIT

# Run main function
main "$@"