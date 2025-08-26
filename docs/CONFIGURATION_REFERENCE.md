# ⚙️ DataStack Configuration Reference

Complete reference for all configuration options across Development, Staging, and Production environments.

## 📁 Configuration File Structure

```
environments/
├── development/
│   ├── .env.dev                    # Development environment variables
│   └── docker-compose.dev.yml     # Development services
├── staging/
│   ├── .env.staging               # Staging environment variables
│   └── docker-compose.staging.yml # Staging services
├── production/
│   ├── .env.prod.template         # Production template (copy to .env.prod)
│   └── docker-compose.prod.yml    # Production services
└── shared/
    ├── configs/                   # Shared configuration files
    └── scripts/                   # Management scripts
```

## 🔧 Environment Variables

### Development (.env.dev)
```bash
# Project settings
COMPOSE_PROJECT_NAME=datastack_dev
ENVIRONMENT=development

# Database configuration
POSTGRES_USER=dev_admin
POSTGRES_PASSWORD=dev_password
POSTGRES_DB=datastack_dev

# Service ports (offset +1 from base)
POSTGRES_PORT=5433
PGADMIN_PORT=5051
SUPERSET_PORT=8089
POSTGREST_PORT=3001
SWAGGER_PORT=8082
REDIS_PORT=6380

# Development features
DEBUG=true
FLASK_ENV=development
SUPERSET_LOAD_EXAMPLES=yes
LOG_LEVEL=debug

# Security (relaxed for development)
SUPERSET_SECRET_KEY=dev-secret-key-change-in-prod
REDIS_MAX_MEMORY=128mb
```

### Staging (.env.staging)
```bash
# Project settings
COMPOSE_PROJECT_NAME=datastack_staging
ENVIRONMENT=staging

# Database configuration
POSTGRES_USER=staging_admin
POSTGRES_PASSWORD=staging_secure_pass_2024
POSTGRES_DB=datastack_staging

# Service ports (offset +2 from base)
POSTGRES_PORT=5434
PGLADMIN_PORT=5052
SUPERSET_PORT=8090
POSTGREST_PORT=3002
SWAGGER_PORT=8083
REDIS_PORT=6381
PROMETHEUS_PORT=9091

# Performance settings
DEBUG=false
FLASK_ENV=production
SUPERSET_LOAD_EXAMPLES=no
LOG_LEVEL=info
SUPERSET_WEBSERVER_TIMEOUT=120
POSTGRES_MAX_CONNECTIONS=100

# Security (enhanced)
SUPERSET_SECRET_KEY=staging-secret-key-complex-2024
REDIS_MAX_MEMORY=512mb
```

### Production (.env.prod - Template)
```bash
# Project settings
COMPOSE_PROJECT_NAME=datastack_prod
ENVIRONMENT=production

# Database configuration (CHANGE THESE!)
POSTGRES_USER=prod_admin
POSTGRES_PASSWORD=CHANGE_THIS_STRONG_PASSWORD_2024!
POSTGRES_DB=datastack_production

# Security keys (GENERATE NEW ONES!)
SUPERSET_SECRET_KEY=GENERATE_STRONG_SECRET_KEY_HERE
GRAFANA_SECRET_KEY=GENERATE_GRAFANA_SECRET_KEY_HERE

# Admin credentials (CHANGE THESE!)
PGADMIN_EMAIL=admin@yourdomain.com
PGLADMIN_PASSWORD=CHANGE_PGADMIN_PASSWORD_2024!
GRAFANA_ADMIN_PASSWORD=CHANGE_GRAFANA_PASSWORD_2024!

# Domain configuration
DOMAIN_NAME=your-production-domain.com

# Service ports (offset +3 from base)
POSTGRES_PORT=5435
PGADMIN_PORT=5053
SUPERSET_PORT=8091
POSTGREST_PORT=3003
SWAGGER_PORT=8084
REDIS_PORT=6382
PROMETHEUS_PORT=9092
GRAFANA_PORT=3010
HTTP_PORT=80
HTTPS_PORT=443

# Performance & security
REDIS_MAX_MEMORY=1gb
POSTGRES_MAX_CONNECTIONS=200
SUPERSET_WEBSERVER_TIMEOUT=300
LOG_LEVEL=error

# SSL configuration
SSL_CERT_PATH=./ssl/cert.pem
SSL_KEY_PATH=./ssl/key.pem

# Backup configuration
BACKUP_RETENTION_DAYS=30
BACKUP_SCHEDULE="0 2 * * *"
```

## 🐳 Docker Compose Configuration

### Service Resource Limits

#### Development (Minimal Resources)
```yaml
services:
  postgres_db_dev:
    # No resource limits - use defaults
    environment:
      POSTGRES_USER: dev_admin
      POSTGRES_PASSWORD: dev_password
    
  superset_dev:
    environment:
      FLASK_ENV: development
      SUPERSET_LOAD_EXAMPLES: "yes"
```

#### Staging (Balanced Resources)
```yaml
services:
  postgres_db_staging:
    deploy:
      resources:
        limits:
          cpus: '2.0'
          memory: 2G
        reservations:
          cpus: '1.0'
          memory: 1G
    
  superset_staging:
    deploy:
      resources:
        limits:
          cpus: '2.0'
          memory: 2G
```

#### Production (Maximum Resources)
```yaml
services:
  postgres_db_prod:
    deploy:
      resources:
        limits:
          cpus: '4.0'
          memory: 4G
        reservations:
          cpus: '2.0'
          memory: 2G
      restart_policy:
        condition: on-failure
        delay: 5s
        max_attempts: 3
```

## 🗄️ Database Configuration

### Development Database
- **Purpose**: Fast development with sample data
- **Data**: Auto-generated sample records
- **Indexes**: Basic performance indexes
- **Constraints**: Minimal validation

### Staging Database
- **Purpose**: Production-like testing
- **Data**: Realistic test datasets
- **Indexes**: Full production indexes
- **Constraints**: Production validation rules
- **Monitoring**: Performance tracking tables

### Production Database
- **Purpose**: Live production data
- **Data**: Real business data
- **Indexes**: Optimized for performance
- **Constraints**: Full validation and security
- **Auditing**: Complete audit trail
- **Security**: Enhanced permissions and roles

## 🔐 Security Configuration

### Development Security
```yaml
# Relaxed security for development
WTF_CSRF_ENABLED: false
TALISMAN_ENABLED: false
ENABLE_CORS: true
AUTH_USER_REGISTRATION: true
```

### Staging Security
```yaml
# Production-like security
WTF_CSRF_ENABLED: true
TALISMAN_ENABLED: true
ENABLE_CORS: false
AUTH_USER_REGISTRATION: false
```

### Production Security
```yaml
# Maximum security
WTF_CSRF_ENABLED: true
TALISMAN_ENABLED: true
ENABLE_CORS: false
AUTH_USER_REGISTRATION: false
ENABLE_PROXY_FIX: true
# SSL/TLS required
# Network restrictions enabled
```

## 📊 Monitoring Configuration

### Development Monitoring
- Basic health checks only
- Debug logging enabled
- No metrics collection

### Staging Monitoring
```yaml
services:
  prometheus_staging:
    image: prom/prometheus:latest
    ports:
      - "9091:9090"
    volumes:
      - ../shared/configs/prometheus-staging.yml:/etc/prometheus/prometheus.yml
```

### Production Monitoring
```yaml
services:
  prometheus_prod:
    # Enhanced configuration
    command:
      - '--storage.tsdb.retention.time=30d'
      - '--web.enable-lifecycle'
  
  grafana_prod:
    environment:
      GF_SECURITY_ADMIN_PASSWORD: ${GRAFANA_ADMIN_PASSWORD}
      GF_USERS_ALLOW_SIGN_UP: 'false'
```

## 🌐 Network Configuration

### Development Network
```yaml
networks:
  datastack_dev:
    driver: bridge
    name: datastack_dev
```

### Staging Network
```yaml
networks:
  datastack_staging:
    driver: bridge
    name: datastack_staging
    # Isolated from other environments
```

### Production Network
```yaml
networks:
  datastack_prod:
    driver: bridge
    name: datastack_prod
    # Additional security configurations
    # SSL termination at nginx level
```

## 💾 Storage Configuration

### Volume Mappings
```yaml
# Development
volumes:
  postgres_dev_data:     # Local development data
  redis_dev_data:        # Cache data
  superset_dev_data:     # Superset configs

# Staging
volumes:
  postgres_staging_data: # Staging test data
  prometheus_staging_data: # Metrics storage

# Production
volumes:
  postgres_prod_data:    # Production data
  grafana_prod_data:     # Dashboards and configs
  # Additional backup volumes
```

### Backup Configuration
```bash
# Production backup settings
BACKUP_RETENTION_DAYS=30
BACKUP_SCHEDULE="0 2 * * *"  # Daily at 2 AM
BACKUP_COMPRESSION=true
BACKUP_ENCRYPTION=true  # If configured
```

## 🔧 Service-Specific Configuration

### PostgreSQL Configuration
```sql
-- Development
max_connections = 50
shared_buffers = 128MB

-- Staging  
max_connections = 100
shared_buffers = 256MB

-- Production
max_connections = 200
shared_buffers = 1GB
effective_cache_size = 2GB
```

### Redis Configuration
```redis
# Development
maxmemory 128mb
maxmemory-policy allkeys-lru

# Staging
maxmemory 512mb  
maxmemory-policy allkeys-lru

# Production
maxmemory 1gb
maxmemory-policy allkeys-lru
save 900 1  # Persistence enabled
```

### Superset Configuration
```python
# Development
ROW_LIMIT = 5000
SUPERSET_WEBSERVER_TIMEOUT = 60
WTF_CSRF_ENABLED = False

# Staging
ROW_LIMIT = 10000
SUPERSET_WEBSERVER_TIMEOUT = 120
WTF_CSRF_ENABLED = True

# Production
ROW_LIMIT = 50000
SUPERSET_WEBSERVER_TIMEOUT = 300
WTF_CSRF_ENABLED = True
```

## 🚀 Performance Tuning

### Development (Speed First)
- Minimal logging
- No resource limits
- Fast startup optimizations
- Sample data pre-loaded

### Staging (Balanced)
- Production-like performance
- Monitoring enabled
- Resource limits applied
- Realistic data volumes

### Production (Reliability First)
- Maximum performance settings
- High availability configuration
- Comprehensive monitoring
- Automated backups
- SSL/TLS encryption

## 🔄 Configuration Management

### Updating Configuration
```bash
# 1. Edit environment file
nano environments/production/.env.prod

# 2. Restart environment to apply changes
./environments/shared/scripts/manage-environments.sh production restart

# 3. Verify changes
./environments/shared/scripts/manage-environments.sh production status
```

### Configuration Validation
```bash
# Check Docker Compose syntax
docker-compose -f environments/production/docker-compose.prod.yml config

# Validate environment variables
cat environments/production/.env.prod

# Test configuration
./environments/shared/scripts/manage-environments.sh production health
```

### Environment Migration
```bash
# Export development data
./environments/shared/scripts/manage-environments.sh development backup

# Import to staging
# (Manual process - see DEPLOYMENT_GUIDE.md)

# Promote staging to production
# (Follow production deployment checklist)
```

## 📚 Configuration Best Practices

### Security
1. **Change all default passwords** in production
2. **Use environment variables** for sensitive data
3. **Enable SSL/TLS** for production
4. **Restrict network access** appropriately
5. **Regular security updates**

### Performance
1. **Set appropriate resource limits**
2. **Configure connection pooling**
3. **Optimize database settings**
4. **Enable caching where appropriate**
5. **Monitor resource usage**

### Reliability
1. **Configure health checks**
2. **Set up monitoring and alerting**
3. **Implement backup strategies**
4. **Use restart policies**
5. **Plan for disaster recovery**

---

This configuration reference provides all the details needed to customize your DataStack deployment for any environment. For step-by-step deployment instructions, see `DEPLOYMENT_GUIDE.md`.