# ⚡ DataStack Quick Start Guide

Get your DataStack multi-environment platform running in under 10 minutes!

## 🚀 Ultra-Quick Setup (3 Commands)

```bash
# 1. Make management script executable
chmod +x environments/shared/scripts/manage-environments.sh

# 2. Start development environment
./environments/shared/scripts/manage-environments.sh development start

# 3. Wait 2-3 minutes, then access services
# 📊 Superset: http://localhost:8089 (admin/admin)
# 🗄️ pgAdmin: http://localhost:5051 (dev@datastack.local/dev_admin_pass)
# 🔗 API: http://localhost:3001
```

That's it! Your development environment is ready.

## 🎯 Environment Overview

| Environment | Use Case | Start Command | Key Ports |
|-------------|----------|---------------|-----------|
| **Development** | Local coding & testing | `./manage-environments.sh development start` | 8089, 5051, 3001 |
| **Staging** | Pre-production testing | `./manage-environments.sh staging start` | 8090, 5052, 3002 |
| **Production** | Live deployment | `./manage-environments.sh production start` | 8091, 5053, 3003 |

## 🔧 Essential Commands

```bash
# Management script path (use from project root)
./environments/shared/scripts/manage-environments.sh

# Basic operations
<script> development start    # Start development
<script> development stop     # Stop development
<script> development status   # Check status
<script> development health   # Health check
<script> development logs     # View logs

# Replace 'development' with 'staging' or 'production' as needed
```

## 📊 Access Your Services

### Development Environment (Default)
After running `development start`, access:

- **📊 Superset Dashboard**: http://localhost:8089
  - Login: `admin` / `admin`
  - Pre-loaded with sample data and dashboards

- **🗄️ Database Admin**: http://localhost:5051
  - Login: `dev@datastack.local` / `dev_admin_pass`
  - PostgreSQL server pre-configured

- **🔗 REST API**: http://localhost:3001
  - Try: `curl http://localhost:3001/users`
  - Interactive docs: http://localhost:8082

- **📚 API Documentation**: http://localhost:8082
  - Complete API explorer with examples

## 🧪 Quick Test Commands

```bash
# Test API endpoints
curl http://localhost:3001/users
curl http://localhost:3001/products
curl http://localhost:3001/user_order_summary

# Check service health
curl http://localhost:3001/rpc/health_check

# View service status
./environments/shared/scripts/manage-environments.sh development status
```

## 🚀 Next Steps

### 1. Explore Development Environment
- Open Superset and explore pre-built dashboards
- Use pgAdmin to examine the database structure
- Test API endpoints with the Swagger UI

### 2. Deploy Staging Environment
```bash
./environments/shared/scripts/manage-environments.sh staging start
# Access at ports 8090, 5052, 3002, etc.
```

### 3. Prepare Production (When Ready)
```bash
# Copy and configure production settings
cp environments/production/.env.prod.template environments/production/.env.prod
# Edit the file with your production values
nano environments/production/.env.prod
# Then start production
./environments/shared/scripts/manage-environments.sh production start
```

## 🚨 Troubleshooting

### Services Won't Start?
```bash
# Check what's using ports
netstat -tulpn | grep -E "(5432|8088|3000)"

# Clean up Docker
docker system prune -f

# Restart Docker service (Linux)
sudo systemctl restart docker
```

### Need Help?
```bash
# Show all available commands
./environments/shared/scripts/manage-environments.sh help

# Check environment health
./environments/shared/scripts/manage-environments.sh development health

# View detailed logs
./environments/shared/scripts/manage-environments.sh development logs
```

### Database Connection Issues?
- Wait 60 seconds after starting (database initialization takes time)
- Check logs: `docker logs postgres_db_dev`
- Verify ports aren't in use by other applications

## 📋 Cheat Sheet

```bash
# Essential commands (copy-paste ready)
cd /path/to/datastack-project

# Start development
./environments/shared/scripts/manage-environments.sh development start

# Check everything is running
./environments/shared/scripts/manage-environments.sh development status

# Test API
curl http://localhost:3001/users

# Access web interfaces
open http://localhost:8089  # Superset
open http://localhost:5051  # pgAdmin
open http://localhost:8082  # API Docs

# Stop everything
./environments/shared/scripts/manage-environments.sh development stop
```

## 🎉 You're Ready!

Your DataStack platform is now running with:
- ✅ Analytics dashboard (Superset)
- ✅ Database management (pgAdmin) 
- ✅ REST API (PostgREST)
- ✅ API documentation (Swagger)
- ✅ Sample data for testing
- ✅ Full monitoring and logging

**Next**: Check out the full `DEPLOYMENT_GUIDE.md` for advanced configuration, production setup, and detailed operations guide.