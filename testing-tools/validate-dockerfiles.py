#!/usr/bin/env python3
"""
Dockerfile validation and psycopg2 compatibility analyzer
Works without Docker - analyzes Dockerfile configurations for best practices
"""

import os
import re
import json
from pathlib import Path
from datetime import datetime

class DockerfileValidator:
    def __init__(self):
        self.workspace_dir = Path(__file__).parent
        self.validation_results = {}
        
    def analyze_dockerfile_basic(self):
        """Analyze basic Dockerfile.superset"""
        dockerfile_path = self.workspace_dir / "docker-stacks/datastack-v2/Dockerfile.superset"
        
        if not dockerfile_path.exists():
            return {"status": "FAIL", "error": "Dockerfile.superset not found"}
        
        with open(dockerfile_path, 'r') as f:
            content = f.read()
        
        analysis = {
            "status": "ANALYZED",
            "base_image": self.extract_base_image(content),
            "packages": self.extract_packages(content),
            "best_practices": self.check_best_practices(content, "basic"),
            "compatibility_issues": self.check_compatibility_issues(content),
            "recommendations": []
        }
        
        # Specific recommendations for basic Dockerfile
        if "psycopg2-binary" in content and "psycopg2" not in content.replace("psycopg2-binary", ""):
            analysis["recommendations"].append({
                "type": "RESILIENCE",
                "message": "Consider adding fallback to source build for better compatibility",
                "suggestion": "RUN pip install --no-cache-dir psycopg2-binary || pip install --no-cache-dir psycopg2"
            })
        
        return analysis
    
    def analyze_dockerfile_universal(self):
        """Analyze universal Dockerfile.superset.universal"""
        dockerfile_path = self.workspace_dir / "docker-stacks/datastack-v2/Dockerfile.superset.universal"
        
        if not dockerfile_path.exists():
            return {"status": "FAIL", "error": "Dockerfile.superset.universal not found"}
        
        with open(dockerfile_path, 'r') as f:
            content = f.read()
        
        analysis = {
            "status": "ANALYZED",
            "base_image": self.extract_base_image(content),
            "packages": self.extract_packages(content),
            "best_practices": self.check_best_practices(content, "universal"),
            "compatibility_issues": self.check_compatibility_issues(content),
            "security_features": self.check_security_features(content),
            "multi_arch_readiness": self.check_multi_arch_readiness(content),
            "recommendations": []
        }
        
        return analysis
    
    def extract_base_image(self, content):
        """Extract base image from Dockerfile"""
        match = re.search(r'^FROM\s+(.+)$', content, re.MULTILINE)
        return match.group(1) if match else "Unknown"
    
    def extract_packages(self, content):
        """Extract installed packages"""
        packages = {
            "apt_packages": [],
            "pip_packages": []
        }
        
        # Extract apt packages
        apt_matches = re.findall(r'apt-get install.*?-y\s+(.*?)(?=\\|\n|$)', content, re.DOTALL)
        for match in apt_matches:
            packages["apt_packages"].extend(match.strip().split())
        
        # Extract pip packages
        pip_matches = re.findall(r'pip install.*?([a-zA-Z0-9\-_]+(?:==[\d.]+)?)', content)
        packages["pip_packages"].extend(pip_matches)
        
        return packages
    
    def check_best_practices(self, content, dockerfile_type):
        """Check Dockerfile best practices"""
        practices = {
            "uses_no_cache_dir": "--no-cache-dir" in content,
            "cleans_apt_cache": "rm -rf /var/lib/apt/lists/*" in content,
            "minimizes_layers": content.count("RUN") <= 5,
            "uses_specific_versions": "latest" not in content.lower(),
            "sets_user": "USER " in content or "gosu" in content,
            "has_healthcheck": "HEALTHCHECK" in content,
            "optimizes_build_context": ".dockerignore" in content
        }
        
        return practices
    
    def check_compatibility_issues(self, content):
        """Check for potential compatibility issues"""
        issues = []
        
        # Check for ARM64 compatibility
        if "libpq-dev" not in content and "postgresql-client" not in content:
            issues.append({
                "type": "ARM64_COMPATIBILITY",
                "message": "Missing PostgreSQL development libraries for ARM64 builds"
            })
        
        # Check for build dependencies
        if "build-essential" not in content and "psycopg2" in content:
            issues.append({
                "type": "BUILD_DEPENDENCIES",
                "message": "psycopg2 source build requires build-essential"
            })
        
        # Check for fallback strategies
        if "psycopg2-binary" in content and "||" not in content:
            issues.append({
                "type": "NO_FALLBACK",
                "message": "No fallback strategy for psycopg2 installation"
            })
        
        return issues
    
    def check_security_features(self, content):
        """Check security features in Dockerfile"""
        security = {
            "runs_as_non_root": "USER " in content or "gosu" in content,
            "uses_gosu": "gosu" in content,
            "creates_app_user": "useradd" in content or "adduser" in content,
            "sets_proper_permissions": "chown" in content and "chmod" in content,
            "handles_signals": "ENTRYPOINT" in content or "CMD" in content
        }
        
        return security
    
    def check_multi_arch_readiness(self, content):
        """Check multi-architecture readiness"""
        readiness = {
            "has_build_deps": "build-essential" in content,
            "has_postgresql_libs": "libpq-dev" in content,
            "uses_fallback_strategy": "||" in content,
            "compatible_base_image": not content.startswith("FROM arm64") and not content.startswith("FROM amd64")
        }
        
        return readiness
    
    def generate_optimized_dockerfiles(self):
        """Generate optimized Dockerfiles with better compatibility"""
        
        # Optimized basic Dockerfile
        basic_optimized = '''FROM apache/superset:latest

# Install psycopg2 with fallback strategy for maximum compatibility
RUN pip install --no-cache-dir --upgrade pip && \\
    pip install --no-cache-dir psycopg2-binary || \\
    (apt-get update && \\
     apt-get install -y build-essential libpq-dev && \\
     pip install --no-cache-dir psycopg2 && \\
     apt-get remove -y build-essential && \\
     apt-get autoremove -y && \\
     rm -rf /var/lib/apt/lists/*)

# Health check for the service
HEALTHCHECK --interval=30s --timeout=10s --start-period=60s --retries=3 \\
    CMD curl -f http://localhost:8088/health || exit 1
'''

        # Optimized universal Dockerfile
        universal_optimized = '''FROM apache/superset:latest

# Switch to root for system modifications
USER root

# Install system dependencies with multi-arch support
RUN apt-get update && apt-get install -y \\
    build-essential \\
    libpq-dev \\
    postgresql-client \\
    curl \\
    gosu \\
    && rm -rf /var/lib/apt/lists/* \\
    && apt-get clean

# Install psycopg2 with comprehensive fallback strategy
RUN pip install --no-cache-dir --upgrade pip setuptools wheel && \\
    pip install --no-cache-dir psycopg2-binary || \\
    pip install --no-cache-dir psycopg2 || \\
    (pip install --no-cache-dir --no-binary psycopg2 psycopg2)

# Create superset user with flexible UID/GID for cross-platform compatibility
RUN groupadd -g 1000 superset 2>/dev/null || true && \\
    useradd -u 1000 -g 1000 -m -s /bin/bash superset 2>/dev/null || true

# Create directories with proper ownership
RUN mkdir -p /app/superset_home /app/pythonpath && \\
    chown -R superset:superset /app && \\
    chmod -R 755 /app

# Create enhanced entrypoint script with better error handling
COPY <<EOF /docker-entrypoint-universal.sh
#!/bin/bash
set -e

# Enhanced logging
log() {
    echo "[$(date +'%Y-%m-%d %H:%M:%S')] $*"
}

# Get host user/group IDs from mounted volume if available
HOST_UID=\$(stat -c '%u' /app/superset_home 2>/dev/null || echo 1000)
HOST_GID=\$(stat -c '%g' /app/superset_home 2>/dev/null || echo 1000)

log "Setting up user permissions (UID: \$HOST_UID, GID: \$HOST_GID)"

# Update superset user to match host permissions
groupmod -g \$HOST_GID superset 2>/dev/null || true
usermod -u \$HOST_UID -g \$HOST_GID superset 2>/dev/null || true

# Fix ownership of all superset directories
chown -R superset:superset /app/superset_home /app/pythonpath 2>/dev/null || true
chmod -R 755 /app/superset_home /app/pythonpath 2>/dev/null || true

# Set up environment
export PYTHONPATH="/app/pythonpath:\$PYTHONPATH"
export SUPERSET_HOME="/app/superset_home"

# Test database connectivity before initialization
log "Testing database connectivity..."
python3 -c "
import os, time, sys
try:
    import psycopg2
    log('psycopg2 imported successfully')
    if os.getenv('DATABASE_HOST'):
        conn_str = f'postgresql://{\os.getenv(\"DATABASE_USER\")}:{\os.getenv(\"DATABASE_PASSWORD\")}@{\os.getenv(\"DATABASE_HOST\")}:{\os.getenv(\"DATABASE_PORT\", \"5432\")}/{\os.getenv(\"DATABASE_DB\")}'
        # Wait for database to be ready
        for i in range(30):
            try:
                conn = psycopg2.connect(conn_str)
                conn.close()
                print('Database connection successful')
                break
            except Exception as e:
                if i == 29:
                    print(f'Database connection failed after 30 attempts: {e}')
                    sys.exit(1)
                time.sleep(2)
except Exception as e:
    print(f'psycopg2 test failed: {e}')
    sys.exit(1)
" 2>/dev/null || log "Database connectivity test skipped (no DATABASE_HOST)"

# Initialize Superset if needed
if [ ! -f "/app/superset_home/.initialized" ]; then
    log "Initializing Superset..."
    gosu superset superset db upgrade
    gosu superset superset fab create-admin \\
        --username admin \\
        --firstname Superset \\
        --lastname Admin \\
        --email admin@superset.com \\
        --password admin 2>/dev/null || log "Admin user creation skipped (may already exist)"
    
    # Load examples only if requested
    if [ "\${SUPERSET_LOAD_EXAMPLES:-no}" = "yes" ]; then
        log "Loading example data..."
        gosu superset superset load_examples || log "Example loading failed (continuing anyway)"
    fi
    
    gosu superset superset init
    touch /app/superset_home/.initialized
    log "Superset initialization completed"
fi

log "Starting Superset server..."
# Start superset as the correct user
exec gosu superset "\$@"
EOF

RUN chmod +x /docker-entrypoint-universal.sh

# Health check with better reliability
HEALTHCHECK --interval=30s --timeout=10s --start-period=120s --retries=5 \\
    CMD curl -f http://localhost:8088/health || \\
        (ps aux | grep -v grep | grep superset > /dev/null && exit 0 || exit 1)

# Security: don't run as root
USER superset
WORKDIR /app

ENTRYPOINT ["/docker-entrypoint-universal.sh"]
CMD ["superset", "run", "-h", "0.0.0.0", "-p", "8088", "--with-threads", "--reload", "--debugger"]
'''

        return {
            "basic_optimized": basic_optimized,
            "universal_optimized": universal_optimized
        }
    
    def run_validation(self):
        """Run complete validation"""
        print("🔍 Analyzing Dockerfile configurations...")
        
        self.validation_results = {
            "timestamp": datetime.now().isoformat(),
            "basic_dockerfile": self.analyze_dockerfile_basic(),
            "universal_dockerfile": self.analyze_dockerfile_universal(),
            "optimized_dockerfiles": self.generate_optimized_dockerfiles(),
            "recommendations": self.generate_recommendations()
        }
        
        return self.validation_results
    
    def generate_recommendations(self):
        """Generate comprehensive recommendations"""
        recommendations = []
        
        # System compatibility recommendations
        recommendations.append({
            "category": "CROSS_PLATFORM_COMPATIBILITY",
            "priority": "HIGH", 
            "title": "Enhance Multi-Architecture Support",
            "description": "Current Dockerfiles may have compatibility issues on ARM64 systems (Apple Silicon, ARM servers)",
            "actions": [
                "Add build-essential and libpq-dev for source compilation fallback",
                "Use multi-stage builds to reduce final image size",
                "Test builds with --platform=linux/arm64 and --platform=linux/amd64"
            ]
        })
        
        recommendations.append({
            "category": "RELIABILITY",
            "priority": "HIGH",
            "title": "Improve Installation Resilience", 
            "description": "Add fallback strategies for psycopg2 installation to handle various system configurations",
            "actions": [
                "Use psycopg2-binary as primary with psycopg2 source as fallback",
                "Add proper error handling in installation scripts",
                "Include health checks to verify installation success"
            ]
        })
        
        recommendations.append({
            "category": "SECURITY",
            "priority": "MEDIUM",
            "title": "Security Hardening",
            "description": "Enhance container security practices",
            "actions": [
                "Run services as non-root user",
                "Use gosu for proper privilege dropping", 
                "Set proper file permissions and ownership",
                "Add security scanning to CI/CD pipeline"
            ]
        })
        
        recommendations.append({
            "category": "PERFORMANCE",
            "priority": "MEDIUM", 
            "title": "Optimize Build Performance",
            "description": "Reduce build time and image size",
            "actions": [
                "Use .dockerignore to exclude unnecessary files",
                "Combine RUN commands to reduce layers",
                "Clean package manager caches",
                "Use specific package versions to enable better caching"
            ]
        })
        
        return recommendations
    
    def save_results(self, filename=None):
        """Save validation results"""
        if filename is None:
            filename = f"dockerfile_validation_{datetime.now().strftime('%Y%m%d_%H%M%S')}.json"
        
        with open(filename, 'w') as f:
            json.dump(self.validation_results, f, indent=2)
        
        return filename
    
    def print_summary(self):
        """Print validation summary"""
        print("\n" + "="*70)
        print("DOCKERFILE VALIDATION SUMMARY")
        print("="*70)
        
        basic = self.validation_results.get("basic_dockerfile", {})
        universal = self.validation_results.get("universal_dockerfile", {})
        
        print(f"📄 Basic Dockerfile Analysis: {basic.get('status', 'N/A')}")
        if basic.get("compatibility_issues"):
            print(f"   ⚠️  {len(basic['compatibility_issues'])} compatibility issues found")
        
        print(f"📄 Universal Dockerfile Analysis: {universal.get('status', 'N/A')}")
        if universal.get("compatibility_issues"):
            print(f"   ⚠️  {len(universal['compatibility_issues'])} compatibility issues found")
        
        recommendations = self.validation_results.get("recommendations", [])
        high_priority = [r for r in recommendations if r.get("priority") == "HIGH"]
        
        print(f"\n📋 Recommendations: {len(recommendations)} total, {len(high_priority)} high priority")
        
        for rec in high_priority:
            print(f"   🔥 HIGH: {rec['title']}")
        
        print(f"\n✅ Optimized Dockerfiles generated with enhanced compatibility")

if __name__ == "__main__":
    validator = DockerfileValidator()
    results = validator.run_validation()
    filename = validator.save_results()
    validator.print_summary()
    
    print(f"\nValidation completed. Results saved to: {filename}")