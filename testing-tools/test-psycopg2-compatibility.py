#!/usr/bin/env python3
"""
Comprehensive test script for Dockerfile and psycopg2 installation
across different systems for Superset compatibility.
"""

import os
import sys
import subprocess
import platform
import json
import time
from datetime import datetime
from pathlib import Path

class SupersetCompatibilityTester:
    def __init__(self):
        self.test_results = {}
        self.system_info = self.get_system_info()
        self.workspace_dir = Path(__file__).parent
        
    def get_system_info(self):
        """Gather system information for compatibility testing."""
        return {
            'platform': platform.platform(),
            'system': platform.system(),
            'machine': platform.machine(),
            'processor': platform.processor(),
            'python_version': platform.python_version(),
            'architecture': platform.architecture(),
            'docker_version': self.get_docker_version(),
            'docker_compose_version': self.get_docker_compose_version()
        }
    
    def get_docker_version(self):
        """Get Docker version."""
        try:
            result = subprocess.run(['docker', '--version'], 
                                  capture_output=True, text=True, timeout=10)
            return result.stdout.strip() if result.returncode == 0 else "Not installed"
        except Exception as e:
            return f"Error: {str(e)}"
    
    def get_docker_compose_version(self):
        """Get Docker Compose version."""
        try:
            result = subprocess.run(['docker', 'compose', 'version'], 
                                  capture_output=True, text=True, timeout=10)
            if result.returncode == 0:
                return result.stdout.strip()
            # Try legacy docker-compose
            result = subprocess.run(['docker-compose', '--version'], 
                                  capture_output=True, text=True, timeout=10)
            return result.stdout.strip() if result.returncode == 0 else "Not installed"
        except Exception as e:
            return f"Error: {str(e)}"
    
    def test_dockerfile_basic(self):
        """Test basic Dockerfile.superset build."""
        print("Testing basic Dockerfile.superset...")
        dockerfile_path = self.workspace_dir / "docker-stacks/datastack-v2/Dockerfile.superset"
        
        if not dockerfile_path.exists():
            return {"status": "FAIL", "error": "Dockerfile.superset not found"}
        
        try:
            # Build the basic Dockerfile
            cmd = [
                'docker', 'build', 
                '-f', str(dockerfile_path),
                '-t', 'superset-test-basic',
                str(dockerfile_path.parent)
            ]
            
            result = subprocess.run(cmd, capture_output=True, text=True, timeout=300)
            
            if result.returncode == 0:
                # Test psycopg2 import
                test_cmd = [
                    'docker', 'run', '--rm', 'superset-test-basic',
                    'python', '-c', 'import psycopg2; print("psycopg2 version:", psycopg2.__version__)'
                ]
                
                test_result = subprocess.run(test_cmd, capture_output=True, text=True, timeout=30)
                
                if test_result.returncode == 0:
                    return {
                        "status": "PASS",
                        "psycopg2_version": test_result.stdout.strip(),
                        "build_output": result.stdout[-500:]  # Last 500 chars
                    }
                else:
                    return {
                        "status": "FAIL",
                        "error": "psycopg2 import failed",
                        "stderr": test_result.stderr
                    }
            else:
                return {
                    "status": "FAIL",
                    "error": "Docker build failed",
                    "stderr": result.stderr
                }
        
        except subprocess.TimeoutExpired:
            return {"status": "FAIL", "error": "Build timeout"}
        except Exception as e:
            return {"status": "FAIL", "error": str(e)}
    
    def test_dockerfile_universal(self):
        """Test universal Dockerfile.superset.universal build."""
        print("Testing universal Dockerfile.superset.universal...")
        dockerfile_path = self.workspace_dir / "docker-stacks/datastack-v2/Dockerfile.superset.universal"
        
        if not dockerfile_path.exists():
            return {"status": "FAIL", "error": "Dockerfile.superset.universal not found"}
        
        try:
            # Build the universal Dockerfile
            cmd = [
                'docker', 'build', 
                '-f', str(dockerfile_path),
                '-t', 'superset-test-universal',
                str(dockerfile_path.parent)
            ]
            
            result = subprocess.run(cmd, capture_output=True, text=True, timeout=600)
            
            if result.returncode == 0:
                # Test psycopg2 import and PostgreSQL client
                test_commands = [
                    'python -c "import psycopg2; print(\'psycopg2 version:\', psycopg2.__version__)"',
                    'which psql',
                    'python -c "import superset; print(\'Superset imported successfully\')"'
                ]
                
                test_results = []
                for test_cmd in test_commands:
                    cmd = ['docker', 'run', '--rm', 'superset-test-universal', 'bash', '-c', test_cmd]
                    test_result = subprocess.run(cmd, capture_output=True, text=True, timeout=30)
                    test_results.append({
                        'command': test_cmd,
                        'returncode': test_result.returncode,
                        'stdout': test_result.stdout.strip(),
                        'stderr': test_result.stderr.strip()
                    })
                
                return {
                    "status": "PASS" if all(r['returncode'] == 0 for r in test_results) else "PARTIAL",
                    "test_results": test_results,
                    "build_output": result.stdout[-500:]
                }
            else:
                return {
                    "status": "FAIL",
                    "error": "Docker build failed",
                    "stderr": result.stderr
                }
        
        except subprocess.TimeoutExpired:
            return {"status": "FAIL", "error": "Build timeout"}
        except Exception as e:
            return {"status": "FAIL", "error": str(e)}
    
    def test_database_connectivity(self):
        """Test database connectivity with different psycopg2 versions."""
        print("Testing database connectivity...")
        
        # Create a test PostgreSQL container
        try:
            # Start PostgreSQL container
            pg_cmd = [
                'docker', 'run', '-d', '--name', 'test-postgres',
                '-e', 'POSTGRES_PASSWORD=testpass',
                '-e', 'POSTGRES_USER=testuser',
                '-e', 'POSTGRES_DB=testdb',
                '-p', '5439:5432',
                'postgres:13'
            ]
            
            subprocess.run(pg_cmd, check=True, capture_output=True)
            time.sleep(10)  # Wait for PostgreSQL to start
            
            # Test connection with both Dockerfiles
            results = {}
            
            for image_name in ['superset-test-basic', 'superset-test-universal']:
                test_script = '''
import psycopg2
import time
import sys

try:
    # Wait a bit more for DB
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
    
    print(f"Connection successful!")
    print(f"PostgreSQL version: {version}")
    print(f"psycopg2 version: {psycopg2.__version__}")
    
    cursor.close()
    conn.close()
    
except Exception as e:
    print(f"Connection failed: {e}")
    sys.exit(1)
'''
                
                # Test connection
                conn_cmd = [
                    'docker', 'run', '--rm', '--add-host', 'host.docker.internal:host-gateway',
                    image_name, 'python', '-c', test_script
                ]
                
                try:
                    conn_result = subprocess.run(conn_cmd, capture_output=True, text=True, timeout=60)
                    results[image_name] = {
                        'status': 'PASS' if conn_result.returncode == 0 else 'FAIL',
                        'output': conn_result.stdout,
                        'error': conn_result.stderr
                    }
                except Exception as e:
                    results[image_name] = {
                        'status': 'ERROR',
                        'error': str(e)
                    }
            
            return results
            
        except Exception as e:
            return {"status": "FAIL", "error": str(e)}
        
        finally:
            # Cleanup PostgreSQL container
            try:
                subprocess.run(['docker', 'stop', 'test-postgres'], capture_output=True)
                subprocess.run(['docker', 'rm', 'test-postgres'], capture_output=True)
            except:
                pass
    
    def test_cross_platform_compatibility(self):
        """Test cross-platform compatibility scenarios."""
        print("Testing cross-platform compatibility...")
        
        compatibility_tests = {}
        
        # Test ARM64 compatibility
        if platform.machine().lower() in ['arm64', 'aarch64']:
            compatibility_tests['arm64'] = "Native ARM64 system detected"
        else:
            compatibility_tests['arm64'] = "x86_64 system - ARM64 emulation available via Docker"
        
        # Test different base images
        test_images = [
            'python:3.9-slim',
            'ubuntu:20.04',
            'debian:bullseye-slim'
        ]
        
        for base_image in test_images:
            try:
                # Create temporary Dockerfile for testing
                temp_dockerfile = f'''
FROM {base_image}
RUN apt-get update && apt-get install -y python3-pip libpq-dev build-essential
RUN pip3 install psycopg2-binary psycopg2
CMD python3 -c "import psycopg2; print('Success with {base_image}')"
'''
                
                # Write temporary Dockerfile
                temp_path = self.workspace_dir / f"Dockerfile.test.{base_image.replace(':', '-').replace('/', '-')}"
                with open(temp_path, 'w') as f:
                    f.write(temp_dockerfile)
                
                # Build and test
                build_cmd = ['docker', 'build', '-f', str(temp_path), '-t', f'test-{base_image.replace(":", "-").replace("/", "-")}', '.']
                result = subprocess.run(build_cmd, capture_output=True, text=True, timeout=300)
                
                if result.returncode == 0:
                    # Test run
                    run_cmd = ['docker', 'run', '--rm', f'test-{base_image.replace(":", "-").replace("/", "-")}']
                    run_result = subprocess.run(run_cmd, capture_output=True, text=True, timeout=30)
                    
                    compatibility_tests[base_image] = {
                        'status': 'PASS' if run_result.returncode == 0 else 'FAIL',
                        'output': run_result.stdout.strip()
                    }
                else:
                    compatibility_tests[base_image] = {
                        'status': 'FAIL',
                        'error': result.stderr
                    }
                
                # Cleanup
                temp_path.unlink(missing_ok=True)
                
            except Exception as e:
                compatibility_tests[base_image] = {
                    'status': 'ERROR',
                    'error': str(e)
                }
        
        return compatibility_tests
    
    def generate_optimization_recommendations(self):
        """Generate recommendations for Dockerfile optimization."""
        recommendations = []
        
        # Check current Dockerfiles
        basic_dockerfile = self.workspace_dir / "docker-stacks/datastack-v2/Dockerfile.superset"
        universal_dockerfile = self.workspace_dir / "docker-stacks/datastack-v2/Dockerfile.superset.universal"
        
        if basic_dockerfile.exists():
            with open(basic_dockerfile, 'r') as f:
                basic_content = f.read()
                
            if 'psycopg2-binary' in basic_content and 'psycopg2' not in basic_content.replace('psycopg2-binary', ''):
                recommendations.append({
                    'type': 'OPTIMIZATION',
                    'file': 'Dockerfile.superset',
                    'suggestion': 'Consider adding fallback to source build: pip install psycopg2-binary || pip install psycopg2'
                })
        
        if universal_dockerfile.exists():
            with open(universal_dockerfile, 'r') as f:
                universal_content = f.read()
                
            if 'apt-get clean' not in universal_content:
                recommendations.append({
                    'type': 'OPTIMIZATION',
                    'file': 'Dockerfile.superset.universal',
                    'suggestion': 'Add "apt-get clean" after package installation to reduce image size'
                })
            
            if '--no-cache-dir' in universal_content:
                recommendations.append({
                    'type': 'GOOD_PRACTICE',
                    'file': 'Dockerfile.superset.universal',
                    'note': 'Good use of --no-cache-dir flag'
                })
        
        # System-specific recommendations
        system = platform.system().lower()
        if system == 'darwin' and platform.machine() == 'arm64':
            recommendations.append({
                'type': 'PLATFORM_SPECIFIC',
                'platform': 'macOS ARM64',
                'suggestion': 'Consider using --platform=linux/amd64 for broader compatibility'
            })
        
        return recommendations
    
    def run_all_tests(self):
        """Run all compatibility tests."""
        print("Starting comprehensive Superset psycopg2 compatibility tests...")
        print(f"System: {self.system_info['platform']}")
        print(f"Docker: {self.system_info['docker_version']}")
        print(f"Docker Compose: {self.system_info['docker_compose_version']}")
        print("-" * 60)
        
        # Run tests
        self.test_results['system_info'] = self.system_info
        self.test_results['basic_dockerfile'] = self.test_dockerfile_basic()
        self.test_results['universal_dockerfile'] = self.test_dockerfile_universal()
        self.test_results['database_connectivity'] = self.test_database_connectivity()
        self.test_results['cross_platform'] = self.test_cross_platform_compatibility()
        self.test_results['recommendations'] = self.generate_optimization_recommendations()
        self.test_results['timestamp'] = datetime.now().isoformat()
        
        return self.test_results
    
    def save_results(self, filename=None):
        """Save test results to JSON file."""
        if filename is None:
            filename = f"superset_compatibility_test_{datetime.now().strftime('%Y%m%d_%H%M%S')}.json"
        
        with open(filename, 'w') as f:
            json.dump(self.test_results, f, indent=2)
        
        print(f"Results saved to: {filename}")
        return filename
    
    def print_summary(self):
        """Print a summary of test results."""
        print("\n" + "="*60)
        print("SUPERSET PSYCOPG2 COMPATIBILITY TEST SUMMARY")
        print("="*60)
        
        # Basic Dockerfile
        basic_status = self.test_results.get('basic_dockerfile', {}).get('status', 'NOT_RUN')
        print(f"Basic Dockerfile (Dockerfile.superset): {basic_status}")
        
        # Universal Dockerfile  
        universal_status = self.test_results.get('universal_dockerfile', {}).get('status', 'NOT_RUN')
        print(f"Universal Dockerfile (Dockerfile.superset.universal): {universal_status}")
        
        # Database connectivity
        db_results = self.test_results.get('database_connectivity', {})
        if isinstance(db_results, dict) and 'superset-test-basic' in db_results:
            basic_conn = db_results['superset-test-basic']['status']
            universal_conn = db_results['superset-test-universal']['status']
            print(f"Database Connectivity - Basic: {basic_conn}")
            print(f"Database Connectivity - Universal: {universal_conn}")
        
        # Cross-platform results
        cross_platform = self.test_results.get('cross_platform', {})
        passing_platforms = sum(1 for result in cross_platform.values() 
                              if isinstance(result, dict) and result.get('status') == 'PASS')
        total_platforms = len([k for k, v in cross_platform.items() 
                             if isinstance(v, dict) and 'status' in v])
        
        if total_platforms > 0:
            print(f"Cross-platform compatibility: {passing_platforms}/{total_platforms} platforms passed")
        
        # Recommendations
        recommendations = self.test_results.get('recommendations', [])
        if recommendations:
            print(f"\nRecommendations: {len(recommendations)} optimization suggestions available")
        
        print("\nFor detailed results, check the generated JSON file.")

if __name__ == "__main__":
    tester = SupersetCompatibilityTester()
    results = tester.run_all_tests()
    filename = tester.save_results()
    tester.print_summary()
    
    print(f"\nTest completed. Results saved to: {filename}")