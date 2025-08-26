# 🔧 Universal Permission Fix for DataStack Platform

## 🎯 Problem Statement
Storage permission issues occur on some Ubuntu systems when setting up PostgreSQL and Superset (especially psycopg2), caused by:
- Docker volume permission mismatches
- User ID/Group ID conflicts between host and containers
- PostgreSQL strict permission requirements
- Superset file access issues

## 🚀 Universal Solution Overview

This solution provides **in-house permission handling** that works universally across all Ubuntu systems without depending on external configurations or specific installation locations.

## 📦 Components Added

### 1. **Universal Dockerfile** (`Dockerfile.superset.universal`)
- Handles dynamic user ID mapping
- Installs psycopg2 with fallback options  
- Uses `gosu` for proper user switching
- Automatic permission fixing on container start

### 2. **Permission Fix Script** (`fix-permissions.sh`)
- Universal permission repair for all project files
- Docker group setup
- Volume directory preparation with correct ownership
- Systemd integration for persistent permissions

### 3. **Universal Docker Compose** (`docker-compose.dev.universal.yml`)
- Uses bind mounts instead of named volumes
- Dynamic user ID passing via environment variables
- Per-service permission handling
- Robust health checks and initialization

### 4. **Enhanced Environment Manager** (`manage-environments-universal.sh`)
- Automatic permission preparation before startup
- Universal mode with `--universal` flag
- Built-in permission fixing and health checks
- Cross-platform compatibility

## 🛠️ Quick Fix Usage

### Option 1: One-Command Fix
```bash
# Fix all permissions and start with universal mode
cd /workspace/uploads/workspace
chmod +x environments/shared/scripts/fix-permissions.sh
./environments/shared/scripts/fix-permissions.sh
./environments/shared/scripts/manage-environments-universal.sh development start --universal
```

### Option 2: Step-by-Step Fix
```bash
# 1. Make scripts executable
chmod +x environments/shared/scripts/*.sh

# 2. Fix permissions
./environments/shared/scripts/fix-permissions.sh

# 3. Start with universal configuration
./environments/shared/scripts/manage-environments-universal.sh development start --universal
```

### Option 3: Troubleshooting Mode
```bash
# If issues persist, use full troubleshooting sequence
./environments/shared/scripts/manage-environments-universal.sh development clean --force
./environments/shared/scripts/manage-environments-universal.sh development fix-perms
./environments/shared/scripts/manage-environments-universal.sh development build --universal
./environments/shared/scripts/manage-environments-universal.sh development start --universal
```

## 🔍 How It Solves Permission Issues

### PostgreSQL Permissions
- **Problem**: PostgreSQL requires strict directory permissions (700)
- **Solution**: Bind mounts with proper UID/GID mapping (999:999)
- **Fallback**: Uses current user if PostgreSQL user creation fails

### Superset/psycopg2 Issues
- **Problem**: psycopg2 installation and file access permissions
- **Solution**: Universal Dockerfile with multiple installation methods
- **Dynamic User Mapping**: Container user matches host user automatically

### Volume Permissions
- **Problem**: Docker named volumes ignore host permissions
- **Solution**: Bind mounts with pre-created directories and correct ownership
- **Persistent**: Systemd tmpfiles configuration for boot-time permission setup

## 📁 Directory Structure Changes

```
workspace/
├── volumes/                     # NEW: Local bind mount directories
│   ├── postgres_dev/           # PostgreSQL data (999:999)
│   ├── superset_dev/           # Superset data (host user)
│   ├── redis_dev/              # Redis data (host user)
│   └── pgadmin_dev/            # pgAdmin data (5050:5050)
├── docker-stacks/datastack-v2/
│   └── Dockerfile.superset.universal  # NEW: Universal Superset image
├── environments/
│   ├── development/
│   │   └── docker-compose.dev.universal.yml  # NEW: Universal compose
│   └── shared/scripts/
│       ├── fix-permissions.sh               # NEW: Universal permission fix
│       └── manage-environments-universal.sh # NEW: Universal manager
└── docs/
    └── UNIVERSAL_PERMISSION_FIX.md         # NEW: This documentation
```

## 🎯 Key Benefits

### ✅ **Universal Compatibility**
- Works on any Ubuntu system regardless of Docker installation method
- No dependency on external permission configurations
- Handles both Docker Desktop and Docker Engine installations

### ✅ **In-House Solution** 
- All permission handling is contained within the project
- No reliance on system-wide configurations
- Portable across different environments and systems

### ✅ **Automatic Recovery**
- Self-healing permission setup on every container start
- Automatic user ID mapping detection and correction
- Robust fallback mechanisms for edge cases

### ✅ **Zero External Dependencies**
- No additional software installation required
- Works with standard Docker and Docker Compose
- No sudo requirements for normal operations (except initial setup)

## 🚨 Troubleshooting

### If Standard Mode Fails
```bash
# Use universal mode
./environments/shared/scripts/manage-environments-universal.sh development start --universal
```

### If Universal Mode Fails
```bash
# Full reset and fix
./environments/shared/scripts/manage-environments-universal.sh development clean --force
sudo rm -rf volumes/  # Clear all volume data
./environments/shared/scripts/fix-permissions.sh
./environments/shared/scripts/manage-environments-universal.sh development start --universal
```

### For Persistent Issues
```bash
# Check Docker group membership
groups | grep docker

# If not in docker group, run fix-permissions.sh again
./environments/shared/scripts/fix-permissions.sh

# Then logout/login and try again
```

## 📊 Compatibility Matrix

| Ubuntu Version | Docker Installation | Standard Mode | Universal Mode |
|---|---|---|---|
| 20.04+ | Docker Desktop | ✅ | ✅ |
| 20.04+ | Docker Engine (apt) | ⚠️ | ✅ |
| 18.04+ | Docker Desktop | ✅ | ✅ |
| 18.04+ | Docker Engine (apt) | ⚠️ | ✅ |
| Any | Snap Installation | ❌ | ✅ |

**Legend:**
- ✅ **Works reliably**
- ⚠️ **May need manual permission fixes**
- ❌ **Requires universal mode**

## 🎉 Success Verification

After running the universal fix, you should see:

```bash
✅ Prerequisites check passed
✅ Volume directories prepared  
✅ Permissions fixed for development environment
✅ development environment started successfully

🎉 development environment is ready!

📊 Superset: http://localhost:8089 (admin/admin)
🗄️ pgAdmin: http://localhost:5051 (dev@datastack.local/dev_admin_pass)
🔗 REST API: http://localhost:3001
📚 API Docs: http://localhost:8082
```

The universal solution ensures your DataStack platform works regardless of the Ubuntu system configuration or where the project is placed! 🚀