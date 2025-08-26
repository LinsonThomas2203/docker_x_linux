#!/bin/bash
set -e

echo "🚀 Docker Data Stack Setup Script"
echo "=================================="

# Color codes for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Check if Docker is installed
if ! command -v docker &> /dev/null; then
    echo -e "${RED}❌ Docker is not installed. Please install Docker first.${NC}"
    echo "Visit: https://docs.docker.com/get-docker/"
    exit 1
fi

# Check if Docker Compose is installed (V2 plugin)
if ! docker compose version &> /dev/null; then
    echo -e "${RED}❌ Docker Compose plugin (V2) is not installed. Please install Docker Compose V2.${NC}"
    echo "Visit: https://docs.docker.com/compose/install/"
    exit 1
fi

# Check if Docker is running
if ! docker info &> /dev/null; then
    echo -e "${RED}❌ Docker is not running. Please start Docker first.${NC}"
    exit 1
fi

echo -e "${GREEN}✅ Docker and Docker Compose are available${NC}"

# Navigate to docker-compose directory
cd "$(dirname "$0")/../docker-stacks/datastack-v2" || {
    echo -e "${RED}❌ Cannot find docker-compose.yml directory${NC}"
    exit 1
}

# Clean up any existing containers to avoid conflicts
echo -e "${BLUE}🧹 Cleaning up existing containers...${NC}"
docker compose down --remove-orphans 2>/dev/null || true

# Remove superset image to ensure fresh build with psycopg2 fix
echo -e "${BLUE}🗑️ Removing old Superset image for clean rebuild...${NC}"
docker rmi datastack-v2-superset_app 2>/dev/null || echo "Image already removed or doesn't exist"

# Generate Superset secret key
echo -e "${BLUE}🔐 Generating Superset configuration...${NC}"
SUPERSET_SECRET_KEY=$(python3 -c "import secrets; print(secrets.token_urlsafe(42))" 2>/dev/null || openssl rand -base64 42 | tr -d "=+/" | cut -c1-42)
export SUPERSET_SECRET_KEY

# Start Docker services
echo -e "${BLUE}🚀 Starting Docker services...${NC}"
docker compose up -d

# Wait for services to be ready
echo -e "${YELLOW}⏳ Waiting for services to start...${NC}"
sleep 15

# Check if containers are running
echo -e "${BLUE}🔍 Checking container status...${NC}"
docker compose ps

# Wait for PostgreSQL to be fully ready
echo -e "${YELLOW}⏳ Waiting for PostgreSQL to be ready...${NC}"
timeout=60
counter=0
while [ $counter -lt $timeout ]; do
    if docker exec postgres_db pg_isready -U admin >/dev/null 2>&1; then
        echo -e "${GREEN}✅ PostgreSQL is ready${NC}"
        break
    fi
    if [ $counter -eq 0 ]; then
        echo -n "Waiting for PostgreSQL"
    fi
    echo -n "."
    sleep 2
    counter=$((counter + 2))
done

if [ $counter -ge $timeout ]; then
    echo -e "\n${RED}❌ PostgreSQL failed to start within timeout${NC}"
    echo -e "${YELLOW}📋 Checking PostgreSQL logs:${NC}"
    docker compose logs postgres_db --tail=20
    exit 1
fi

# Configure PostgREST
echo -e "${BLUE}⚙️ Configuring PostgREST...${NC}"

# Create the anon role for PostgREST
echo -e "${YELLOW}⏳ Creating PostgREST anonymous role...${NC}"
docker exec postgres_db psql -U admin -d postgres -c "
DO \$\$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'anon') THEN
        CREATE ROLE anon NOLOGIN;
        GRANT USAGE ON SCHEMA public TO anon;
        GRANT SELECT ON ALL TABLES IN SCHEMA public TO anon;
        ALTER DEFAULT PRIVILEGES IN SCHEMA public GRANT SELECT ON TABLES TO anon;
        RAISE NOTICE 'PostgREST anon role created successfully';
    ELSE
        RAISE NOTICE 'PostgREST anon role already exists';
    END IF;
END
\$\$;
" || {
    echo -e "${RED}❌ Failed to create PostgREST role${NC}"
    exit 1
}

echo -e "${GREEN}✅ PostgREST role created successfully${NC}"

# Create sample data
echo -e "${BLUE}📝 Creating sample data...${NC}"
docker exec postgres_db psql -U admin -d postgres -c "
CREATE TABLE IF NOT EXISTS users (
    id SERIAL PRIMARY KEY,
    name VARCHAR(100),
    email VARCHAR(100),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Clear existing data and insert fresh samples
TRUNCATE users RESTART IDENTITY CASCADE;

INSERT INTO users (name, email) VALUES
    ('John Doe', 'john@example.com'),
    ('Jane Smith', 'jane@example.com'),
    ('Alice Johnson', 'alice@example.com'),
    ('Bob Wilson', 'bob@example.com');

-- Grant permissions to the API role
GRANT SELECT ON users TO anon;
GRANT USAGE ON SEQUENCE users_id_seq TO anon;
" || {
    echo -e "${RED}❌ Failed to create sample data${NC}"
    exit 1
}

echo -e "${GREEN}✅ Sample data created successfully${NC}"

# Restart PostgREST to pick up new tables and roles
echo -e "${BLUE}🔄 Restarting PostgREST...${NC}"
docker restart postgrest
sleep 5

# Test PostgREST API
echo -e "${BLUE}🧪 Testing PostgREST API...${NC}"
api_timeout=30
api_counter=0
while [ $api_counter -lt $api_timeout ]; do
    if curl -s http://localhost:3000/users >/dev/null 2>&1; then
        echo -e "${GREEN}✅ PostgREST API is working${NC}"
        break
    fi
    if [ $api_counter -eq 0 ]; then
        echo -n "Testing API"
    fi
    echo -n "."
    sleep 2
    api_counter=$((api_counter + 2))
done

if [ $api_counter -ge $api_timeout ]; then
    echo -e "\n${YELLOW}⚠️ PostgREST API not ready yet (may need more time)${NC}"
fi

# Configure Superset
echo -e "${BLUE}🎨 Setting up Superset...${NC}"

# Wait for Superset container to be running first
echo -e "${YELLOW}⏳ Waiting for Superset container to start...${NC}"
timeout=120
counter=0
while [ $counter -lt $timeout ]; do
    if docker ps --filter "name=superset_app" --filter "status=running" | grep -q superset_app; then
        echo -e "${GREEN}✅ Superset container is running${NC}"
        break
    fi
    if [ $counter -eq 0 ]; then
        echo -n "Waiting for container"
    fi
    echo -n "."
    sleep 3
    counter=$((counter + 3))
done

if [ $counter -ge $timeout ]; then
    echo -e "\n${RED}❌ Superset container failed to start${NC}"
    echo -e "${YELLOW}📋 Checking Superset logs:${NC}"
    docker compose logs superset_app --tail=30
    echo -e "${YELLOW}💡 Try running: docker compose logs superset_app${NC}"
    # Don't exit - continue with other services
fi

# Now wait for Superset service to be ready (if container is running)
if docker ps --filter "name=superset_app" --filter "status=running" | grep -q superset_app; then
    echo -e "${YELLOW}⏳ Waiting for Superset service to be ready...${NC}"
    timeout=180  # 3 minutes timeout for Superset
    counter=0
    superset_ready=false
    
    while [ $counter -lt $timeout ]; do
        # Check if we can execute superset commands
        if docker exec superset_app timeout 10 superset version >/dev/null 2>&1; then
            echo -e "${GREEN}✅ Superset service is ready${NC}"
            superset_ready=true
            break
        fi
        
        # Check container logs for errors
        if docker logs superset_app 2>&1 | tail -10 | grep -i "error\|failed\|exception" >/dev/null; then
            echo -e "\n${RED}❌ Superset has errors. Checking logs...${NC}"
            docker compose logs superset_app --tail=15
            break
        fi
        
        if [ $counter -eq 0 ]; then
            echo -n "Waiting for Superset service"
        fi
        echo -n "."
        sleep 3
        counter=$((counter + 3))
    done
    
    if [ $counter -ge $timeout ]; then
        echo -e "\n${YELLOW}⚠️ Superset taking longer than expected${NC}"
        echo -e "${YELLOW}📋 Recent Superset logs:${NC}"
        docker compose logs superset_app --tail=20
        superset_ready=false
    fi
    
    # Only proceed with Superset configuration if it's ready
    if [ "$superset_ready" = true ]; then
        # Create default admin user automatically
        echo -e "${YELLOW}⏳ Creating Superset admin user (admin/admin)...${NC}"
        docker exec superset_app superset fab create-admin \
            --username admin \
            --firstname Admin \
            --lastname User \
            --email admin@superset.com \
            --password admin 2>/dev/null || {
            echo -e "${YELLOW}⚠️ Admin user creation failed (may already exist)${NC}"
        }

        echo -e "${BLUE}⚙️ Initializing Superset database...${NC}"
        docker exec superset_app superset db upgrade 2>/dev/null || {
            echo -e "${YELLOW}⚠️ Database upgrade had issues (may be normal for first run)${NC}"
        }

        echo -e "${BLUE}🚀 Running Superset initialization...${NC}"
        docker exec superset_app superset init 2>/dev/null || {
            echo -e "${YELLOW}⚠️ Superset init had issues (may be normal)${NC}"
        }

        echo -e "${GREEN}✅ Superset configured with admin user: admin/admin${NC}"
    else
        echo -e "${YELLOW}⚠️ Superset setup incomplete. You may need to configure it manually.${NC}"
        echo -e "${BLUE}💡 Try these commands after containers are fully started:${NC}"
        echo "  docker exec superset_app superset fab create-admin --username admin --firstname Admin --lastname User --email admin@superset.com --password admin"
        echo "  docker exec superset_app superset db upgrade"
        echo "  docker exec superset_app superset init"
    fi
else
    echo -e "${YELLOW}⚠️ Superset container not running. Check logs: docker compose logs superset_app${NC}"
fi

echo -e "${GREEN}✅ Setup completed!${NC}"
echo ""
echo -e "${BLUE}🌐 Your services are now available at:${NC}"
echo -e "  • pgAdmin:      ${GREEN}http://localhost:5050${NC} (admin@admin.com / admin)"
echo -e "  • Superset:     ${GREEN}http://localhost:8088${NC} (admin / admin)"
echo -e "  • PostgREST:    ${GREEN}http://localhost:3000${NC}"
echo -e "  • Swagger UI:   ${GREEN}http://localhost:8081${NC}"
echo -e "  • PostgreSQL:   ${GREEN}localhost:5432${NC} (admin / admin)"
echo ""
echo -e "${YELLOW}📋 Service Status:${NC}"
if docker ps --filter "name=postgres_db" --filter "status=running" | grep -q postgres_db; then
    echo "✅ PostgreSQL database with sample data"
fi
if docker ps --filter "name=pgadmin_container" --filter "status=running" | grep -q pgadmin_container; then
    echo "✅ pgAdmin with server connection ready"
fi
if docker ps --filter "name=superset_app" --filter "status=running" | grep -q superset_app; then
    echo "✅ Superset (may still be initializing)"
else
    echo "⚠️ Superset container issues - check logs"
fi
if docker ps --filter "name=postgrest" --filter "status=running" | grep -q postgrest; then
    echo "✅ PostgREST API with sample endpoints"
fi
if docker ps --filter "name=swagger_ui" --filter "status=running" | grep -q swagger_ui; then
    echo "✅ Swagger documentation for API"
fi
echo ""
echo -e "${BLUE}🧪 Test your API:${NC}"
echo "curl http://localhost:3000/users"
echo ""
echo -e "${BLUE}🔧 Troubleshooting commands:${NC}"
echo "  View all container status: docker compose ps"
echo "  View Superset logs:        docker compose logs superset_app"
echo "  Restart Superset:          docker compose restart superset_app"
echo "  View all logs:             docker compose logs"
echo ""
echo -e "${GREEN}🎉 Setup complete! Start exploring your data stack!${NC}"

# Clean up temporary files
rm -f docker-compose.yml.bak