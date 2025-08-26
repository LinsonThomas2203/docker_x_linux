# 🚀 DataStack Multi-Environment Deployment Guide

## 📋 Overview

This guide provides complete instructions for deploying the DataStack analytics platform across Development, Staging, and Production environments. Each environment is completely isolated and can run simultaneously on the same machine or be deployed to separate servers.

## 🎯 Prerequisites

### System Requirements
- **Docker**: 20.10+ 
- **Docker Compose**: 2.0+
- **Memory**: Minimum 8GB RAM (16GB+ recommended for production)
- **Disk Space**: 50GB+ free space
- **Network**: Ports 5432-5435, 8088-8091, 3000-3003, 8081-8084, 6379-6382, 9090-9092, 3010, 80, 443

### Software Dependencies
```bash
# Ubuntu/Debian
sudo apt update
sudo apt install docker.io docker-compose git curl

# CentOS/RHEL
sudo yum install docker docker-compose git curl
sudo systemctl enable --now docker

# macOS (with Homebrew)
brew install docker docker-compose git

# Windows
# Install Docker Desktop from docker.com
```

## 🔧 Initial Setup

### 1. Clone and Prepare
```bash
# If starting from scratch
git clone <your-repository>
cd datastack-environments

# Or extract from archive
unzip datastack-environments.zip
cd datastack-environments
```

### 2. Make Scripts Executable
```bash
chmod +x environments/shared/scripts/manage-environments.sh
chmod +x management-scripts/*.sh
```

### 3. Verify Docker Installation
```bash
docker --version
docker-compose --version
docker system info
```

## 🚀 Environment Deployment

### Development Environment

**Purpose**: Local development, testing, debugging
**Security Level**: Low (development passwords, debug enabled)
**Resource Usage**: Light (optimized for development)

```bash
# Start development environment
./environments/shared/scripts/manage-environments.sh development start

# Verify services are running
./environments/shared/scripts/manage-environments.sh development status

# Check health
./environments/shared/scripts/manage-environments.sh development health
```

**Access URLs** (Development):
- 📊 **Superset**: http://localhost:8089 (admin/admin)
- 🗄️ **pgAdmin**: http://localhost:5051 (dev@datastack.local/dev_admin_pass)
- 🔗 **API**: http://localhost:3001
- 📚 **API Docs**: http://localhost:8082
- 🐘 **PostgreSQL**: localhost:5433 (dev_admin/dev_password)

### Staging Environment

**Purpose**: Pre-production testing, performance validation
**Security Level**: Medium (secure passwords, monitoring enabled)
**Resource Usage**: Medium (production-like performance)

```bash
# Start staging environment
./environments/shared/scripts/manage-environments.sh staging start

# Monitor system performance
./environments/shared/scripts/manage-environments.sh staging status

# View monitoring metrics
curl http://localhost:9091/metrics
```

**Access URLs** (Staging):
- 📊 **Superset**: http://localhost:8090
- 🗄️ **pgAdmin**: http://localhost:5052
- 🔗 **API**: http://localhost:3002
- 📚 **API Docs**: http://localhost:8083
- 📈 **Prometheus**: http://localhost:9091
- 🐘 **PostgreSQL**: localhost:5434

### Production Environment

**Purpose**: Live production deployment
**Security Level**: High (encrypted, restricted access, monitoring)
**Resource Usage**: High (optimized for performance and reliability)

**⚠️ IMPORTANT**: Configure production environment before deployment!

```bash
# 1. Create production configuration
cp environments/production/.env.prod.template environments/production/.env.prod

# 2. Edit production settings (CHANGE ALL PASSWORDS!)
nano environments/production/.env.prod

# 3. Create SSL certificates directory
mkdir -p environments/production/ssl

# 4. Generate or copy SSL certificates
# Self-signed (for testing):
openssl req -x509 -nodes -days 365 -newkey rsa:2048 \
  -keyout environments/production/ssl/key.pem \
  -out environments/production/ssl/cert.pem

# 5. Create backup directory
mkdir -p environments/production/backups

# 6. Start production environment
./environments/shared/scripts/manage-environments.sh production start
```

**Access URLs** (Production):
- 🌐 **Main Portal**: https://localhost (or your domain)
- 📊 **Superset**: https://localhost/superset/
- 🔗 **API**: https://localhost/api/
- 📈 **Grafana**: https://localhost/grafana/
- 🗄️ **pgAdmin**: https://localhost/pgladmin/ (internal networks only)

## 🔐 Security Configuration

### Development Security (Basic)
```bash
# Default credentials (ONLY for development)
Database: dev_admin / dev_password
pgAdmin: dev@datastack.local / dev_admin_pass
Superset: admin / admin
```

### Staging Security (Enhanced)
```bash
# Configured in .env.staging
Database: staging_admin / staging_secure_pass_2024
pgAdmin: admin@datastack-staging.local / staging_admin_pass_2024
```

### Production Security (Maximum)
**🚨 CRITICAL**: Change ALL default values in `.env.prod`

```bash
# Required changes in .env.prod:
POSTGRES_PASSWORD=YOUR_SECURE_DB_PASSWORD_HERE
SUPERSET_SECRET_KEY=GENERATE_RANDOM_SECRET_KEY_HERE
GRAFANA_ADMIN_PASSWORD=YOUR_GRAFANA_PASSWORD_HERE
PGADMIN_PASSWORD=YOUR_PGADMIN_PASSWORD_HERE
DOMAIN_NAME=your-production-domain.com
```

**Generate secure passwords:**
```bash
# Generate random passwords
openssl rand -base64 32  # For database password
openssl rand -hex 32     # For secret keys
```

## 🔄 Operations Guide

### Starting Environments
```bash
# Start specific environment
./environments/shared/scripts/manage-environments.sh <environment> start

# Start all environments (for testing)
./environments/shared/scripts/manage-environments.sh development start
./environments/shared/scripts/manage-environments.sh staging start
./environments/shared/scripts/manage-environments.sh production start
```

### Stopping Environments
```bash
# Stop specific environment
./environments/shared/scripts/manage-environments.sh <environment> stop

# Emergency stop all
docker stop $(docker ps -q)
```

### Monitoring and Health Checks
```bash
# Check environment health
./environments/shared/scripts/manage-environments.sh <environment> health

# View service status
./environments/shared/scripts/manage-environments.sh <environment> status

# View logs
./environments/shared/scripts/manage-environments.sh <environment> logs

# Follow logs in real-time
docker-compose -f environments/<environment>/docker-compose.<env>.yml logs -f
```

### Backup and Recovery
```bash
# Create backup
./environments/shared/scripts/manage-environments.sh <environment> backup

# List available backups
ls -la environments/<environment>/backups/

# Restore from backup (example)
docker exec postgres_db_prod pg_restore -U prod_admin -d datastack_production /backups/backup_file.sql
```

## 🚨 Troubleshooting

### Common Issues

**1. Port Conflicts**
```bash
# Check port usage
netstat -tulpn | grep -E "(5432|8088|3000)"
sudo lsof -i :5432

# Solution: Stop conflicting services or change ports in .env files
```

**2. Docker Issues**
```bash
# Check Docker status
docker system df
docker system info

# Clean up if needed
docker system prune -f
docker volume prune -f
```

**3. Permission Issues**
```bash
# Fix script permissions
chmod +x environments/shared/scripts/manage-environments.sh
chmod +x management-scripts/*.sh

# Fix Docker permissions (Linux)
sudo usermod -aG docker $USER
newgrp docker
```

**4. Memory Issues**
```bash
# Check memory usage
docker stats

# Increase Docker memory limits (Docker Desktop)
# Settings > Resources > Advanced > Memory: 8GB+
```

**5. Service Won't Start**
```bash
# Check specific service logs
docker logs <container_name>

# Common fixes:
# - Wait for database to fully initialize (30-60 seconds)
# - Check environment file syntax
# - Verify no port conflicts
# - Ensure sufficient disk space
```

### Environment-Specific Issues

**Development Environment:**
- Database initialization takes 30-60 seconds
- Superset may need 2-3 minutes to fully load
- Sample data is automatically created

**Staging Environment:**
- Prometheus needs time to collect initial metrics
- Monitor resource usage as it's production-like
- Check monitoring dashboards after 5 minutes

**Production Environment:**
- SSL certificate issues: Check cert files exist and are readable
- Nginx startup: Verify upstream services are healthy first
- Grafana: Check datasource connections after startup

## 📊 Performance Tuning

### Development (Optimize for Speed)
```yaml
# Already configured for fast startup
# Minimal resource allocation
# Debug logging enabled
```

### Staging (Balance Performance/Resources)
```yaml
# Resource limits configured
# Monitoring enabled
# Production-like performance
```

### Production (Optimize for Reliability)
```yaml
# High resource allocation
# Multiple replicas where applicable
# Comprehensive monitoring
# Automated backups
```

## 🔄 Deployment Workflow

### Development → Staging → Production
```bash
# 1. Develop and test locally
./environments/shared/scripts/manage-environments.sh development start
# ... develop features

# 2. Deploy to staging for testing
./environments/shared/scripts/manage-environments.sh staging start
# ... integration testing

# 3. Deploy to production
./environments/shared/scripts/manage-environments.sh production start
# ... live deployment
```

### Parallel Development
```bash
# Multiple developers can run different environments
Developer A: ./environments/shared/scripts/manage-environments.sh development start
Developer B: ./environments/shared/scripts/manage-environments.sh staging start
DevOps: ./environments/shared/scripts/manage-environments.sh production start
```

## 📈 Monitoring and Alerting

### Built-in Monitoring
- **Development**: Basic health checks
- **Staging**: Prometheus metrics
- **Production**: Prometheus + Grafana + comprehensive logging

### Key Metrics to Monitor
- Database connections and query performance
- API response times and error rates
- System resource usage (CPU, memory, disk)
- Service availability and uptime

### Accessing Monitoring
```bash
# Staging Prometheus
curl http://localhost:9091/metrics

# Production Grafana
https://localhost/grafana/
# Default login: admin / [your_grafana_password]
```

## 🔒 Security Best Practices

### Development
- Use only on isolated development machines
- Never expose to external networks
- Regularly update base images

### Staging
- Use secure passwords
- Limit network access
- Regular security updates
- Monitor access logs

### Production
- **MANDATORY**: Change all default passwords
- Enable SSL/TLS for all connections
- Implement network firewalls
- Regular security audits and updates
- Monitor for security events
- Backup encryption
- Access logging and audit trails

## 📚 Additional Resources

### Documentation Files
- `environments/README.md` - Environment overview
- `docs/README.md` - Main project documentation
- `project-structure.md` - Project organization
- Individual service documentation in respective directories

### Configuration Files
- `.env.*` files - Environment-specific settings
- `docker-compose.*.yml` - Service definitions
- `environments/shared/configs/` - Shared configurations

### Management Scripts
- `manage-environments.sh` - Main management script
- `setup.sh` - Original setup script
- `manage.sh` - Original management script

### Support and Community
- Check GitHub issues for common problems
- Review Docker and service-specific documentation
- Monitor system logs for troubleshooting information

---

**🎉 Congratulations!** You now have a complete, fireproof multi-environment DataStack deployment that can be deployed anywhere and scale from development to enterprise production use.