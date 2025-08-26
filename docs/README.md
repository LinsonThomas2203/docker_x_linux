# 🚀 DataStack Multi-Environment Platform

A comprehensive, production-ready analytics platform with PostgreSQL, Superset, PostgREST API, and complete multi-environment deployment support.

## ⚡ Quick Start (3 Commands)
docker stop $(docker ps -aq) && docker rm $(docker ps -aq)
docker system prune -a --volumes

```bash
# 1. Make scripts executable
chmod +x management-scripts/setup.sh management-scripts/manage.sh

# 2. Run automated setup (everything included!)
./management-scripts/setup.sh

# 3. Access your analytics platform
# 📊 Superset: http://localhost:8089 (admin/admin)
# 🗄️ pgAdmin: http://localhost:5051 (admin@admin.com/admin)
# 🔗 API: http://localhost:3000
# 📚 API Docs: http://localhost:8081

# Note: Docker must be installed and running on your system
```

## 🏗️ What You Get

### 🎯 **Three Complete Environments**
- **Development** (ports 5433, 8089, 3001, 8082, 6380) - Fast local development
- **Staging** (ports 5434, 8090, 3002, 8083, 6381, 9091) - Production-like testing  
- **Production** (ports 5435, 8091, 3003, 8084, 6382, 9092, 3010, 80/443) - Enterprise deployment

### 📊 **Analytics Stack**
- **Apache Superset** - Interactive dashboards and data visualization
- **PostgreSQL** - High-performance database with sample data
- **PostgREST** - Automatic REST API from your database
- **pgAdmin** - Web-based database administration
- **Redis** - Caching and session management

### 🔧 **DevOps & Monitoring** 
- **Prometheus** - Metrics collection (staging/production)
- **Grafana** - Monitoring dashboards (production)
- **Nginx** - Load balancer with SSL support (production)
- **Automated backups** - Database backup and restore system

## 📋 Prerequisites

- **Docker**: 20.10+ with Docker Compose V2 enabled
- **Memory**: 8GB+ RAM recommended
- **Disk**: 50GB+ free space
- **OS**: Linux, macOS, or Windows with Docker Desktop
- **Network**: Internet access for pulling Docker images

⚠️ **Important**: This project uses `docker compose` (V2) syntax. Ensure Docker Desktop has Compose V2 enabled.

## 🚀 Environment Management

### Start Any Environment
```bash
# Development (lightweight, sample data)
./management-scripts/manage.sh start

# For advanced multi-environment management:
chmod +x environments/shared/scripts/manage-environments.sh
./environments/shared/scripts/manage-environments.sh development start
./environments/shared/scripts/manage-environments.sh staging start
./environments/shared/scripts/manage-environments.sh production start
```

### Monitor and Control
```bash
# Basic management
./management-scripts/manage.sh stop    # Stop services
./management-scripts/manage.sh logs    # View logs
./management-scripts/manage.sh status  # Check status

# Advanced environment management
./environments/shared/scripts/manage-environments.sh development status
./environments/shared/scripts/manage-environments.sh development logs
./environments/shared/scripts/manage-environments.sh development health
./environments/shared/scripts/manage-environments.sh development stop
```

## 🔗 Service Access

### Development Environment (Default Setup)
- 📊 **Superset**: http://localhost:8088 (admin/admin)
- 🗄️ **pgAdmin**: http://localhost:5050 (admin@admin.com/admin)  
- 🔗 **REST API**: http://localhost:3000
- 📚 **API Docs**: http://localhost:8081
- 🐘 **PostgreSQL**: localhost:5432 (admin/admin)

### Multi-Environment Setup
- 📊 **Dev Superset**: http://localhost:8089 (admin/admin)
- 🗄️ **Dev pgAdmin**: http://localhost:5051 (dev@datastack.local/dev_admin_pass)  
- 🔗 **Dev API**: http://localhost:3001
- 📚 **Dev API Docs**: http://localhost:8082
- 🐘 **Dev PostgreSQL**: localhost:5433 (dev_admin/dev_password)

### Staging Environment
- 📊 **Superset**: http://localhost:8090
- 📈 **Prometheus**: http://localhost:9091
- 🔗 **API**: http://localhost:3002

### Production Environment
- 🌐 **Main Portal**: https://localhost (or your domain)
- 📊 **Superset**: https://localhost/superset/
- 📈 **Grafana**: https://localhost/grafana/
- 🔗 **API**: https://localhost/api/

## 🧪 Test Your Setup

```bash
# Test API endpoints (default setup)
curl http://localhost:3000/users
curl http://localhost:3000/products

# Test multi-environment setup
curl http://localhost:3001/users
curl http://localhost:3001/products
curl http://localhost:3001/rpc/health_check

# Check service status
./management-scripts/manage.sh status

# For multi-environment
./environments/shared/scripts/manage-environments.sh development status

# View sample data in Superset
# Default: Open http://localhost:8088 and explore pre-built dashboards
# Multi-env: Open http://localhost:8089 and explore pre-built dashboards
```

## 🔐 Production Setup

**⚠️ IMPORTANT**: Configure production before deployment!

```bash
# 1. Copy production template
cp environments/production/.env.prod.template environments/production/.env.prod

# 2. Edit with YOUR secure passwords (MANDATORY!)
nano environments/production/.env.prod

# 3. Generate SSL certificates
mkdir -p environments/production/ssl
openssl req -x509 -nodes -days 365 -newkey rsa:2048 \
  -keyout environments/production/ssl/key.pem \
  -out environments/production/ssl/cert.pem

# 4. Start production
./environments/shared/scripts/manage-environments.sh production start
```

## 📊 Backup Management

```bash
# Create backup (multi-environment setup)
./environments/shared/scripts/backup-restore.sh backup development

# List backups
./environments/shared/scripts/backup-restore.sh list

# Restore backup
./environments/shared/scripts/backup-restore.sh restore development backup_file.sql.gz

# Clean old backups (keep 7 days)
./environments/shared/scripts/backup-restore.sh cleanup all 7
```

## 🛠️ Advanced Features

### API Usage Examples
```bash
# Default setup (port 3000)
curl "http://localhost:3000/users?role=eq.admin&select=id,name,email"
curl "http://localhost:3000/products?name=ilike.*laptop*&price=gte.100"

# Multi-environment setup (port 3001)
curl "http://localhost:3001/users?role=eq.admin&select=id,name,email"
curl "http://localhost:3001/products?name=ilike.*laptop*&price=gte.100"
curl "http://localhost:3001/user_order_summary?order=total_spent.desc&limit=10"
```

### Database Schema
- **Users** - Customer and user management
- **Products** - Product catalog with categories
- **Orders** - Order processing and tracking
- **Analytics Views** - Pre-built reports and summaries

### Monitoring
- **Development**: Basic health checks
- **Staging**: Prometheus metrics collection
- **Production**: Full Grafana dashboards + alerting

## 📚 Documentation

- **[🚀 Quick Start Guide](docs/QUICK_START.md)** - Get running in 5 minutes
- **[📖 Deployment Guide](docs/DEPLOYMENT_GUIDE.md)** - Complete deployment instructions
- **[⚙️ Configuration Reference](docs/CONFIGURATION_REFERENCE.md)** - All configuration options
- **[🔗 API Reference](docs/API_REFERENCE.md)** - Complete API documentation
- **[🔧 Troubleshooting Guide](docs/TROUBLESHOOTING_GUIDE.md)** - Fix common issues

## 🏢 Architecture

```
┌─────────────────────────────────────────────────────────────┐
│                    DataStack Platform                       │
├─────────────────────────────────────────────────────────────┤
│  Development    │    Staging     │    Production            │
├─────────────────┼────────────────┼─────────────────────────┤
│  🔧 Fast Dev    │  🧪 Testing    │  🚀 Enterprise          │
│  📊 Superset    │  📊 Superset   │  📊 Superset            │
│  🗄️  pgAdmin    │  🗄️  pgAdmin   │  🗄️  pgAdmin (secured)  │
│  🔗 PostgREST   │  🔗 PostgREST  │  🔗 PostgREST           │
│  🐘 PostgreSQL  │  🐘 PostgreSQL │  🐘 PostgreSQL          │
│  🔴 Redis       │  🔴 Redis      │  🔴 Redis               │
│                 │  📈 Prometheus │  📈 Prometheus          │
│                 │                │  📊 Grafana             │
│                 │                │  🌐 Nginx + SSL         │
└─────────────────┴────────────────┴─────────────────────────┘
```

## 🎯 Use Cases

### For Developers
- **Rapid Prototyping**: Start coding immediately with pre-configured stack
- **API Development**: PostgREST provides instant REST API
- **Data Visualization**: Create dashboards without complex setup

### For Data Teams
- **Analytics Platform**: Full Superset installation with sample dashboards
- **Data Exploration**: pgAdmin for database management
- **Performance Testing**: Staging environment mirrors production

### For DevOps
- **Multi-Environment**: Separate dev/staging/production with different configs
- **Monitoring**: Built-in Prometheus/Grafana stack
- **Backup/Restore**: Automated database backup management
- **SSL/Security**: Production-ready security configuration

## 🚨 Troubleshooting

### Quick Fixes
```bash
# Docker not found error
# Ensure Docker is installed and running:
sudo systemctl start docker  # Linux
# or restart Docker Desktop on macOS/Windows

# Services won't start
docker system prune -f
./management-scripts/manage.sh stop
./management-scripts/setup.sh

# For multi-environment setup
./environments/shared/scripts/manage-environments.sh development clean
./environments/shared/scripts/manage-environments.sh development start

# Port conflicts
netstat -tulpn | grep -E "(5433|8089|3001)"
# Change ports in respective .env files if needed

# Database issues
docker logs postgres_db_dev
./environments/shared/scripts/manage-environments.sh development health

# Environment file issues
# Ensure correct .env files exist:
# - development: .env.dev
# - staging: .env.staging  
# - production: .env.prod
```

### Get Help
- Check `docs/TROUBLESHOOTING_GUIDE.md` for detailed solutions
- Review container logs: `docker logs <container_name>`
- Verify system requirements and Docker installation

## 🤝 Contributing

This is a complete, self-contained analytics platform. You can:

1. **Customize**: Modify configurations for your specific needs
2. **Extend**: Add new services to docker-compose files
3. **Deploy**: Use as-is for production deployments
4. **Learn**: Study the multi-environment architecture

## 📄 License

Open source - feel free to use, modify, and distribute for any purpose.

---

## 🎉 Ready to Start?

```bash
# Clone or extract this repository
cd datastack-platform

# Quick start with automated setup
./management-scripts/setup.sh

# Or start manually
./management-scripts/manage.sh start

# Open your browser (default setup)
open http://localhost:8088  # Superset
open http://localhost:5050  # pgAdmin  
open http://localhost:8081  # API Docs

# For multi-environment setup
./environments/shared/scripts/manage-environments.sh development start
open http://localhost:8089  # Multi-env Superset
open http://localhost:5051  # Multi-env pgAdmin  
open http://localhost:8082  # Multi-env API Docs
```

**🚀 Your complete analytics platform is now running!**

For detailed instructions, see `docs/QUICK_START.md` or `docs/DEPLOYMENT_GUIDE.md`.