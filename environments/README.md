# 🚀 Multi-Environment DataStack Deployment Guide

This directory contains configurations for deploying DataStack across three environments: Development, Staging, and Production.

## 🏗️ Environment Overview

| Environment | Purpose | Port Offset | Security Level |
|-------------|---------|-------------|----------------|
| **Development** | Local development and testing | +1 (5433, 8089, etc.) | Low - Debug enabled |
| **Staging** | Pre-production testing | +2 (5434, 8090, etc.) | Medium - Production-like |
| **Production** | Live deployment | +3 (5435, 8091, etc.) | High - Hardened security |

## 📁 Structure

```
environments/
├── development/           # Development environment
│   ├── docker-compose.dev.yml
│   └── .env.dev
├── staging/              # Staging environment  
│   ├── docker-compose.staging.yml
│   └── .env.staging
├── production/           # Production environment
│   ├── docker-compose.prod.yml
│   ├── .env.prod.template
│   └── backups/          # Production backups
├── shared/               # Shared configurations
│   ├── configs/          # Configuration files
│   ├── scripts/          # Management scripts
│   └── volumes/          # Shared volume data
└── README.md            # This file
```

## 🚦 Quick Start

### 1. Make Management Script Executable
```bash
chmod +x environments/shared/scripts/manage-environments.sh
```

### 2. Start Development Environment
```bash
./environments/shared/scripts/manage-environments.sh development start
```

### 3. Access Development Services
- 📊 **Superset**: http://localhost:8089
- 🗄️ **pgAdmin**: http://localhost:5051  
- 🔗 **PostgREST API**: http://localhost:3001
- 📚 **Swagger UI**: http://localhost:8082

## 🛠️ Management Commands

### Basic Operations
```bash
# Start environment
./manage-environments.sh <environment> start

# Stop environment  
./manage-environments.sh <environment> stop

# Restart environment
./manage-environments.sh <environment> restart

# Check status
./manage-environments.sh <environment> status

# View logs
./manage-environments.sh <environment> logs
```

### Advanced Operations
```bash
# Health check
./manage-environments.sh <environment> health

# Create database backup
./manage-environments.sh <environment> backup

# Build images
./manage-environments.sh <environment> build

# Clean up environment
./manage-environments.sh <environment> clean
```

## 🔧 Environment-Specific Setup

### Development Environment
- **Purpose**: Local development with sample data
- **Features**: Debug logging, hot reloading, sample data pre-loaded
- **Security**: Minimal (passwords visible, CORS enabled)

```bash
# Start development
./manage-environments.sh development start

# Quick health check
curl http://localhost:3001/health_check
```

### Staging Environment  
- **Purpose**: Production-like testing environment
- **Features**: Performance monitoring, limited examples
- **Security**: Enhanced (secure passwords, monitoring enabled)

```bash
# Start staging
./manage-environments.sh staging start

# Check Prometheus metrics
curl http://localhost:9091/metrics
```

### Production Environment
- **Purpose**: Live production deployment
- **Features**: High availability, monitoring, SSL, backup automation
- **Security**: Maximum (encrypted connections, restricted access)

**⚠️ Important**: Configure production environment before first use:

```bash
# 1. Copy and configure environment file
cp environments/production/.env.prod.template environments/production/.env.prod

# 2. Edit with your production values
nano environments/production/.env.prod

# 3. Generate SSL certificates (if needed)
mkdir -p environments/production/ssl

# 4. Start production environment
./manage-environments.sh production start
```

## 🔐 Security Considerations

### Development
- Default passwords (change for any network-accessible deployment)
- CORS enabled for easier testing
- Verbose logging enabled

### Staging  
- Secure passwords required
- Basic monitoring enabled
- Production-like security settings

### Production
- **🚨 CRITICAL**: Change all default passwords
- SSL/TLS encryption required
- Network access restrictions
- Automated backups
- Security monitoring

## 📊 Service Port Mapping

| Service | Development | Staging | Production |
|---------|-------------|---------|------------|
| PostgreSQL | 5433 | 5434 | 5435 |
| pgAdmin | 5051 | 5052 | 5053 |
| Superset | 8089 | 8090 | 8091 |
| PostgREST | 3001 | 3002 | 3003 |
| Swagger UI | 8082 | 8083 | 8084 |
| Redis | 6380 | 6381 | 6382 |
| Prometheus | - | 9091 | 9092 |
| Grafana | - | - | 3010 |
| Nginx | - | - | 80/443 |

## 🔄 Deployment Workflow

### Recommended Flow
1. **Develop** in `development` environment
2. **Test** in `staging` environment  
3. **Deploy** to `production` environment

```bash
# 1. Development
./manage-environments.sh development start
# ... develop and test locally

# 2. Staging  
./manage-environments.sh staging start
# ... integration testing

# 3. Production
./manage-environments.sh production start
# ... live deployment
```

## 📋 Troubleshooting

### Common Issues

**Port Conflicts**
```bash
# Check what's using ports
netstat -tulpn | grep -E "(5432|8088|3000)"

# Stop all environments
./manage-environments.sh development stop
./manage-environments.sh staging stop
./manage-environments.sh production stop
```

**Docker Issues**
```bash
# Clean up Docker resources
docker system prune -f
docker volume prune -f

# Rebuild images
./manage-environments.sh <environment> build
```

**Database Connection Issues**
```bash
# Check database health
./manage-environments.sh <environment> health

# View database logs
docker logs postgres_db_<environment>
```

### Getting Help
```bash
# Show usage information
./manage-environments.sh help

# List available environments  
./manage-environments.sh list
```

## 🔧 Customization

### Adding Custom Services
1. Edit the appropriate `docker-compose.<env>.yml` file
2. Add service configuration
3. Update port mappings and environment variables
4. Test the changes

### Environment Variables
- Development: `.env.dev` 
- Staging: `.env.staging`
- Production: `.env.prod` (copy from template)

### Configuration Files
All shared configurations are in `environments/shared/configs/`:
- Database initialization scripts
- Application configurations  
- Nginx configurations
- Monitoring configurations

## 📚 Next Steps

1. **Start with Development**: Get familiar with the stack
2. **Configure Staging**: Test production-like scenarios
3. **Prepare Production**: Set up monitoring, backups, SSL
4. **Monitor & Maintain**: Use built-in monitoring and backup tools

For detailed service documentation, refer to the main project README.md file.