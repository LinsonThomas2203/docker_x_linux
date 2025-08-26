# 🔧 DataStack Troubleshooting Guide

Comprehensive guide to diagnose and fix common issues across all environments.

## 🚨 Quick Diagnostics

### System Health Check
```bash
# Check all environments at once
for env in development staging production; do
    echo "=== $env Environment ==="
    ./environments/shared/scripts/manage-environments.sh $env health
    echo ""
done
```

### Docker System Status
```bash
# Check Docker system health
docker system info
docker system df

# Check running containers
docker ps

# Check container resource usage
docker stats --no-stream
```

## 🐳 Docker Issues

### Problem: Services Won't Start
**Symptoms**: `docker-compose up` fails, containers exit immediately

**Diagnosis**:
```bash
# Check container logs
docker logs <container_name>

# Check Docker daemon
systemctl status docker  # Linux
docker system info       # All platforms

# Check available resources
docker system df
df -h  # Disk space
free -h  # Memory (Linux)
```

**Solutions**:
```bash
# Clean up Docker system
docker system prune -f
docker volume prune -f

# Restart Docker daemon (Linux)
sudo systemctl restart docker

# Remove and recreate containers
./environments/shared/scripts/manage-environments.sh development clean
./environments/shared/scripts/manage-environments.sh development start

# Check for port conflicts
netstat -tulpn | grep -E "(5432|8088|3000)"
```

### Problem: Port Conflicts
**Symptoms**: "Port already in use" errors

**Diagnosis**:
```bash
# Check what's using your ports
lsof -i :5432
lsof -i :8088
netstat -tulpn | grep -E "(5432|8088|3000)"
```

**Solutions**:
```bash
# Stop conflicting services
sudo systemctl stop postgresql  # If system PostgreSQL is running

# Kill process using port
sudo kill -9 $(lsof -ti:5432)

# Change ports in environment files
nano environments/development/.env.dev
# Update POSTGRES_PORT, SUPERSET_PORT, etc.

# Use different environment ports
./environments/shared/scripts/manage-environments.sh staging start  # Different ports
```

## 🗄️ Database Issues

### Problem: Database Connection Refused
**Symptoms**: "Connection refused", "Could not connect to server"

**Diagnosis**:
```bash
# Check database container
docker ps | grep postgres
docker logs postgres_db_dev

# Test connection directly
docker exec -it postgres_db_dev psql -U dev_admin -d datastack_dev

# Check if database is ready
./environments/shared/scripts/manage-environments.sh development health
```

**Solutions**:
```bash
# Wait for database initialization (first startup takes 30-60 seconds)
sleep 60

# Restart database container
docker restart postgres_db_dev

# Check environment variables
docker exec postgres_db_dev env | grep POSTGRES

# Recreate database with fresh data
./environments/shared/scripts/manage-environments.sh development clean
./environments/shared/scripts/manage-environments.sh development start
```

### Problem: Database Performance Issues
**Symptoms**: Slow queries, timeouts, high CPU usage

**Diagnosis**:
```bash
# Monitor database performance
docker exec postgres_db_dev psql -U dev_admin -d datastack_dev -c "
SELECT query, state, query_start, now() - query_start as duration
FROM pg_stat_activity 
WHERE state != 'idle' 
ORDER BY duration DESC;"

# Check database size
docker exec postgres_db_dev psql -U dev_admin -d datastack_dev -c "
SELECT pg_size_pretty(pg_database_size('datastack_dev'));"
```

**Solutions**:
```bash
# Increase database resources (edit docker-compose file)
# Add under postgres service:
deploy:
  resources:
    limits:
      memory: 2G
      cpus: '2.0'

# Optimize database configuration
# Add custom postgresql.conf if needed

# Clean up old data
docker exec postgres_db_dev psql -U dev_admin -d datastack_dev -c "VACUUM ANALYZE;"
```

## 🌐 Web Service Issues

### Problem: Superset Won't Load
**Symptoms**: "502 Bad Gateway", loading forever, blank page

**Diagnosis**:
```bash
# Check Superset container
docker logs superset_dev

# Check if Superset is responding
curl -I http://localhost:8089

# Check database connection from Superset
docker exec superset_dev superset db upgrade
```

**Solutions**:
```bash
# Wait for full initialization (2-3 minutes on first start)
sleep 180

# Restart Superset container
docker restart superset_dev

# Check Superset configuration
docker exec superset_dev cat /app/superset_config.py

# Reinitialize Superset
docker exec superset_dev superset db upgrade
docker exec superset_dev superset init
```

### Problem: API Endpoints Not Working
**Symptoms**: "404 Not Found", "Connection refused" for API calls

**Diagnosis**:
```bash
# Check PostgREST container
docker logs postgrest_dev

# Test API health
curl http://localhost:3001/rpc/health_check

# Check database schema
docker exec postgres_db_dev psql -U dev_admin -d datastack_dev -c "\dt api.*"
```

**Solutions**:
```bash
# Restart PostgREST
docker restart postgrest_dev

# Check database permissions
docker exec postgres_db_dev psql -U dev_admin -d datastack_dev -c "
GRANT USAGE ON SCHEMA api TO api_user, anon;
GRANT SELECT ON ALL TABLES IN SCHEMA api TO api_user, anon;"

# Reload database schema
./environments/shared/scripts/manage-environments.sh development restart
```

## 🔐 Authentication Issues

### Problem: Cannot Login to Superset
**Symptoms**: "Invalid credentials", login page loops

**Diagnosis**:
```bash
# Check admin user exists
docker exec superset_dev superset fab list-users

# Check Superset logs
docker logs superset_dev | grep -i auth
```

**Solutions**:
```bash
# Create admin user
docker exec -it superset_dev superset fab create-admin \
    --username admin \
    --firstname Admin \
    --lastname User \
    --email admin@example.com \
    --password admin

# Reset admin password
docker exec -it superset_dev superset fab reset-password \
    --username admin \
    --password admin
```

### Problem: Cannot Access pgAdmin
**Symptoms**: Login fails, "Invalid credentials"

**Solutions**:
```bash
# Default credentials for development:
# Email: dev@datastack.local
# Password: dev_admin_pass

# Reset pgAdmin password (recreate container)
docker rm -f pgadmin_dev
./environments/shared/scripts/manage-environments.sh development start
```

## 🔧 Performance Issues

### Problem: Slow Performance
**Symptoms**: High response times, timeouts, system lag

**Diagnosis**:
```bash
# Check system resources
docker stats
htop  # or top
df -h

# Check container resource limits
docker inspect <container_name> | grep -A 10 Resources
```

**Solutions**:
```bash
# Increase Docker memory limits (Docker Desktop)
# Settings > Resources > Memory: 8GB+

# Stop unnecessary containers
docker stop $(docker ps -q)
./environments/shared/scripts/manage-environments.sh development start

# Use staging environment for better performance
./environments/shared/scripts/manage-environments.sh staging start

# Clean up Docker system
docker system prune -f
docker volume prune -f
```

## 🌐 Network Issues

### Problem: Services Can't Communicate
**Symptoms**: Internal connection errors, service discovery fails

**Diagnosis**:
```bash
# Check Docker networks
docker network ls
docker network inspect datastack_dev

# Test container connectivity
docker exec superset_dev ping postgres_db_dev
docker exec superset_dev nslookup postgres_db_dev
```

**Solutions**:
```bash
# Recreate Docker network
docker network rm datastack_dev
./environments/shared/scripts/manage-environments.sh development start

# Check service names in docker-compose files
# Ensure services use correct hostnames (e.g., postgres_db_dev, not localhost)
```

## 📊 Environment-Specific Issues

### Development Environment
```bash
# Common issues:
# - Sample data not loading: Wait 60 seconds after start
# - Debug logs overwhelming: Normal in development
# - Superset examples not showing: Check SUPERSET_LOAD_EXAMPLES=yes

# Quick reset:
./environments/shared/scripts/manage-environments.sh development clean
./environments/shared/scripts/manage-environments.sh development start
```

### Staging Environment
```bash
# Common issues:
# - Prometheus not collecting metrics: Wait 5 minutes after start
# - No monitoring data: Check Prometheus targets at http://localhost:9091/targets
# - Performance different from dev: Expected (production-like resources)

# Check monitoring:
curl http://localhost:9091/metrics
curl http://localhost:3002/rpc/get_dashboard_stats
```

### Production Environment
```bash
# Critical checks before deployment:
# 1. All passwords changed in .env.prod
# 2. SSL certificates in place
# 3. Firewall rules configured
# 4. Backup strategy implemented

# Production-specific diagnostics:
./environments/shared/scripts/manage-environments.sh production backup
curl https://yourdomain.com/api/health_check
docker logs nginx_prod
```

## 🚨 Emergency Recovery

### Complete System Reset
```bash
#!/bin/bash
# Nuclear option - destroys all data!
echo "WARNING: This will destroy ALL data. Press Ctrl+C to cancel."
sleep 10

# Stop all containers
docker stop $(docker ps -q)

# Remove all containers
docker rm $(docker ps -aq)

# Remove all volumes (DATA LOSS!)
docker volume rm $(docker volume ls -q)

# Clean system
docker system prune -af

# Restart from scratch
./environments/shared/scripts/manage-environments.sh development start
```

### Backup Recovery
```bash
# List available backups
ls -la environments/*/backups/

# Restore from backup (example for development)
BACKUP_FILE="environments/development/backups/dev_backup_20240120_143022.sql.gz"
gunzip -c $BACKUP_FILE | docker exec -i postgres_db_dev psql -U dev_admin -d datastack_dev
```

## 📋 Diagnostic Checklist

### Before Asking for Help
- [ ] Checked Docker daemon is running
- [ ] Verified sufficient disk space (>10GB free)
- [ ] Confirmed adequate memory (>4GB available)
- [ ] Reviewed container logs
- [ ] Tested with clean environment (`clean` + `start`)
- [ ] Checked for port conflicts
- [ ] Verified environment file syntax
- [ ] Waited adequate time for initialization (3-5 minutes)

### Information to Collect
```bash
# System information
uname -a
docker --version
docker-compose --version

# Environment status
./environments/shared/scripts/manage-environments.sh development status

# Container logs
docker logs postgres_db_dev > postgres.log
docker logs superset_dev > superset.log
docker logs postgrest_dev > postgrest.log

# System resources
docker stats --no-stream > docker_stats.txt
df -h > disk_usage.txt
```

## 📞 Getting Additional Help

### Log Collection
```bash
# Collect all logs for troubleshooting
mkdir troubleshooting_logs
cd troubleshooting_logs

# System info
docker system info > docker_info.txt
docker-compose --version > versions.txt

# Container logs
for container in $(docker ps --format "{{.Names}}"); do
    docker logs $container > ${container}.log 2>&1
done

# Environment configs
cp -r ../environments/*/docker-compose*.yml .
cp -r ../environments/*/.env.* . 2>/dev/null || true

# Create archive
tar -czf datastack_troubleshooting_$(date +%Y%m%d_%H%M%S).tar.gz *
```

### Community Resources
- Check GitHub issues for similar problems
- Review Docker and PostgreSQL documentation
- Search Stack Overflow for specific error messages
- Contact your system administrator for infrastructure issues

---

This troubleshooting guide covers 90% of common issues. For persistent problems, use the log collection script above and seek help with specific error messages and system information.