#!/usr/bin/env python3
"""
Comprehensive psycopg2 system compatibility test
Tests installation methods and compatibility across different systems without requiring Docker
"""

import os
import sys
import platform
import subprocess
import json
import tempfile
from datetime import datetime
from pathlib import Path

class Psycopg2CompatibilityTester:
    def __init__(self):
        self.system_info = self.get_system_info()
        self.test_results = {}
        
    def get_system_info(self):
        """Comprehensive system information gathering"""
        info = {
            'platform': platform.platform(),
            'system': platform.system(),
            'machine': platform.machine(),
            'processor': platform.processor(),
            'architecture': platform.architecture(),
            'python_version': platform.python_version(),
            'python_implementation': platform.python_implementation(),
            'libc_ver': platform.libc_ver(),
        }
        
        # Additional system details
        try:
            if platform.system() == 'Linux':
                # Get Linux distribution info
                try:
                    import distro
                    info['linux_distro'] = {
                        'name': distro.name(),
                        'version': distro.version(),
                        'codename': distro.codename()
                    }
                except ImportError:
                    # Fallback for systems without distro package
                    try:
                        with open('/etc/os-release', 'r') as f:
                            os_release = {}
                            for line in f:
                                if '=' in line:
                                    key, value = line.strip().split('=', 1)
                                    os_release[key] = value.strip('"')
                            info['linux_distro'] = os_release
                    except:
                        info['linux_distro'] = 'Unknown'
        except:
            pass
            
        return info
    
    def test_python_environment(self):
        """Test Python environment compatibility"""
        print("🐍 Testing Python environment...")
        
        results = {
            'python_executable': sys.executable,
            'python_path': sys.path,
            'pip_available': False,
            'pip_version': None,
            'venv_support': False,
            'wheel_support': False
        }
        
        # Test pip availability
        try:
            import pip
            results['pip_available'] = True
            results['pip_version'] = pip.__version__
        except ImportError:
            try:
                result = subprocess.run([sys.executable, '-m', 'pip', '--version'], 
                                      capture_output=True, text=True, timeout=10)
                if result.returncode == 0:
                    results['pip_available'] = True
                    results['pip_version'] = result.stdout.strip()
            except:
                pass
        
        # Test virtual environment support
        try:
            import venv
            results['venv_support'] = True
        except ImportError:
            pass
        
        # Test wheel support
        try:
            import wheel
            results['wheel_support'] = True
        except ImportError:
            pass
        
        return results
    
    def test_system_dependencies(self):
        """Test system-level dependencies for psycopg2"""
        print("🔧 Testing system dependencies...")
        
        results = {
            'postgresql_dev_libs': False,
            'build_tools': False,
            'compiler': False,
            'pkg_config': False
        }
        
        # Test for PostgreSQL development libraries
        lib_paths = [
            '/usr/include/postgresql',
            '/usr/include/pgsql',
            '/usr/local/include/postgresql',
            '/usr/local/include/pgsql',
            '/opt/homebrew/include/postgresql',  # macOS Homebrew
            '/usr/include/libpq-fe.h',
        ]
        
        for path in lib_paths:
            if os.path.exists(path):
                results['postgresql_dev_libs'] = True
                break
        
        # Test for build tools
        build_commands = ['gcc', 'clang', 'make', 'cc']
        for cmd in build_commands:
            try:
                subprocess.run(['which', cmd], capture_output=True, check=True, timeout=5)
                results['build_tools'] = True
                results['compiler'] = cmd
                break
            except:
                continue
        
        # Test pkg-config
        try:
            subprocess.run(['pkg-config', '--version'], capture_output=True, check=True, timeout=5)
            results['pkg_config'] = True
        except:
            pass
        
        return results
    
    def test_psycopg2_installation_methods(self):
        """Test different psycopg2 installation methods"""
        print("💾 Testing psycopg2 installation methods...")
        
        methods = {
            'psycopg2_binary': {
                'command': 'psycopg2-binary',
                'description': 'Binary wheel (recommended for most cases)',
                'status': 'UNKNOWN',
                'error': None
            },
            'psycopg2_source': {
                'command': 'psycopg2',
                'description': 'Source compilation (requires dev libraries)',
                'status': 'UNKNOWN',
                'error': None
            },
            'psycopg2_no_binary': {
                'command': 'psycopg2 --no-binary psycopg2',
                'description': 'Force source compilation',
                'status': 'UNKNOWN',
                'error': None
            }
        }
        
        # Test each method in isolation (simulation)
        for method_name, method_info in methods.items():
            try:
                # Simulate pip install --dry-run (we can't actually install in this environment)
                cmd = [sys.executable, '-m', 'pip', 'install', '--dry-run', '--no-deps'] + method_info['command'].split()
                result = subprocess.run(cmd, capture_output=True, text=True, timeout=30)
                
                if result.returncode == 0:
                    methods[method_name]['status'] = 'LIKELY_SUCCESS'
                else:
                    methods[method_name]['status'] = 'LIKELY_FAIL'
                    methods[method_name]['error'] = result.stderr
                    
            except Exception as e:
                methods[method_name]['status'] = 'ERROR'
                methods[method_name]['error'] = str(e)
        
        return methods
    
    def test_database_drivers_compatibility(self):
        """Test compatibility with different database drivers"""
        print("🗄️ Testing database driver compatibility...")
        
        drivers = {
            'psycopg2': {
                'postgresql_versions': ['9.6', '10', '11', '12', '13', '14', '15', '16'],
                'features': ['connection_pooling', 'async_support', 'copy_support', 'json_support'],
                'compatibility': 'HIGH'
            },
            'psycopg2_binary': {
                'postgresql_versions': ['9.6', '10', '11', '12', '13', '14', '15', '16'],
                'features': ['connection_pooling', 'async_support', 'copy_support', 'json_support'],
                'compatibility': 'HIGH',
                'notes': 'Pre-compiled, no build dependencies needed'
            }
        }
        
        # Test for existing psycopg2 installation
        existing_installation = {
            'installed': False,
            'version': None,
            'location': None,
            'binary_type': None
        }
        
        try:
            import psycopg2
            existing_installation['installed'] = True
            existing_installation['version'] = psycopg2.__version__
            existing_installation['location'] = psycopg2.__file__
            
            # Detect if it's binary or source build
            if 'site-packages' in psycopg2.__file__ and '.whl' in psycopg2.__file__:
                existing_installation['binary_type'] = 'wheel'
            elif 'psycopg2-binary' in psycopg2.__file__:
                existing_installation['binary_type'] = 'binary_package'
            else:
                existing_installation['binary_type'] = 'source_build'
                
        except ImportError:
            pass
        
        return {
            'drivers': drivers,
            'existing_installation': existing_installation
        }
    
    def test_architecture_compatibility(self):
        """Test architecture-specific compatibility"""
        print("🏗️ Testing architecture compatibility...")
        
        arch_info = {
            'current_arch': platform.machine(),
            'supported_wheels': [],
            'compilation_needed': False,
            'cross_compilation': False
        }
        
        # Common architectures and their psycopg2 support
        arch_support = {
            'x86_64': {'wheels_available': True, 'compilation_support': 'EXCELLENT'},
            'amd64': {'wheels_available': True, 'compilation_support': 'EXCELLENT'},
            'arm64': {'wheels_available': True, 'compilation_support': 'GOOD'},
            'aarch64': {'wheels_available': True, 'compilation_support': 'GOOD'},
            'armv7l': {'wheels_available': False, 'compilation_support': 'FAIR'},
            'i386': {'wheels_available': False, 'compilation_support': 'GOOD'},
            's390x': {'wheels_available': False, 'compilation_support': 'FAIR'},
            'ppc64le': {'wheels_available': False, 'compilation_support': 'FAIR'}
        }
        
        current_arch = platform.machine().lower()
        if current_arch in arch_support:
            arch_info['wheels_available'] = arch_support[current_arch]['wheels_available']
            arch_info['compilation_support'] = arch_support[current_arch]['compilation_support']
            
            if not arch_support[current_arch]['wheels_available']:
                arch_info['compilation_needed'] = True
        
        return arch_info
    
    def generate_installation_recommendations(self):
        """Generate system-specific installation recommendations"""
        
        recommendations = []
        
        system = self.system_info['system'].lower()
        machine = self.system_info['machine'].lower()
        
        # General recommendation
        recommendations.append({
            'priority': 'PRIMARY',
            'method': 'psycopg2-binary',
            'command': 'pip install psycopg2-binary',
            'description': 'Recommended for most users - pre-compiled binary wheel',
            'pros': ['No build dependencies', 'Fast installation', 'Works on most systems'],
            'cons': ['Slightly larger size', 'May not work on very old systems']
        })
        
        # System-specific recommendations
        if system == 'darwin':  # macOS
            if machine == 'arm64':  # Apple Silicon
                recommendations.append({
                    'priority': 'ALTERNATIVE',
                    'method': 'Homebrew + psycopg2',
                    'command': 'brew install postgresql && pip install psycopg2',
                    'description': 'For Apple Silicon Macs with Homebrew',
                    'pros': ['Optimized for Apple Silicon', 'Native performance'],
                    'cons': ['Requires Homebrew', 'More setup steps']
                })
            
        elif system == 'linux':
            # Ubuntu/Debian
            recommendations.append({
                'priority': 'ALTERNATIVE',
                'method': 'System packages + source build',
                'command': 'sudo apt-get install libpq-dev python3-dev && pip install psycopg2',
                'description': 'For Ubuntu/Debian systems preferring source builds',
                'pros': ['System integration', 'Latest features'],
                'cons': ['Requires dev packages', 'Longer build time']
            })
            
            # RHEL/CentOS/Fedora
            recommendations.append({
                'priority': 'ALTERNATIVE',
                'method': 'RPM packages + source build',
                'command': 'sudo yum install postgresql-devel python3-devel && pip install psycopg2',
                'description': 'For RHEL/CentOS/Fedora systems',
                'pros': ['System integration', 'Package manager managed'],
                'cons': ['Requires admin privileges', 'Distribution specific']
            })
        
        # Fallback for problematic systems
        recommendations.append({
            'priority': 'FALLBACK',
            'method': 'Conda installation',
            'command': 'conda install psycopg2',
            'description': 'For systems where pip installation fails',
            'pros': ['Handles dependencies automatically', 'Works in isolated environments'],
            'cons': ['Requires Conda/Anaconda', 'May be outdated']
        })
        
        return recommendations
    
    def generate_dockerfile_optimizations(self):
        """Generate Dockerfile optimization suggestions based on system analysis"""
        
        optimizations = []
        
        # Multi-stage build recommendation
        optimizations.append({
            'type': 'MULTI_STAGE_BUILD',
            'title': 'Use Multi-Stage Build for Smaller Images',
            'dockerfile_snippet': '''
# Build stage
FROM apache/superset:latest as builder
USER root
RUN apt-get update && apt-get install -y build-essential libpq-dev
RUN pip install --no-cache-dir psycopg2

# Runtime stage  
FROM apache/superset:latest
USER root
RUN apt-get update && apt-get install -y libpq5 && rm -rf /var/lib/apt/lists/*
COPY --from=builder /usr/local/lib/python*/site-packages/psycopg2* /usr/local/lib/python*/site-packages/
USER superset
''',
            'benefits': ['Smaller final image', 'No build tools in production', 'Better security']
        })
        
        # ARM64 compatibility
        optimizations.append({
            'type': 'ARM64_COMPATIBILITY',
            'title': 'Enhanced ARM64 Support',
            'dockerfile_snippet': '''
FROM apache/superset:latest
USER root

# Install dependencies with ARM64 compatibility
RUN apt-get update && \\
    DEBIAN_FRONTEND=noninteractive apt-get install -y \\
    build-essential \\
    libpq-dev \\
    postgresql-client \\
    && rm -rf /var/lib/apt/lists/*

# Install psycopg2 with architecture detection
RUN if [ "$(uname -m)" = "aarch64" ]; then \\
        pip install --no-cache-dir psycopg2-binary || \\
        pip install --no-cache-dir psycopg2; \\
    else \\
        pip install --no-cache-dir psycopg2-binary; \\
    fi
''',
            'benefits': ['Works on both x86_64 and ARM64', 'Automatic architecture detection', 'Fallback strategy']
        })
        
        return optimizations
    
    def run_comprehensive_test(self):
        """Run all compatibility tests"""
        print("🧪 Starting comprehensive psycopg2 compatibility analysis...")
        print(f"System: {self.system_info['platform']}")
        print("-" * 60)
        
        self.test_results = {
            'timestamp': datetime.now().isoformat(),
            'system_info': self.system_info,
            'python_environment': self.test_python_environment(),
            'system_dependencies': self.test_system_dependencies(),
            'installation_methods': self.test_psycopg2_installation_methods(),
            'database_compatibility': self.test_database_drivers_compatibility(),
            'architecture_compatibility': self.test_architecture_compatibility(),
            'recommendations': self.generate_installation_recommendations(),
            'dockerfile_optimizations': self.generate_dockerfile_optimizations()
        }
        
        return self.test_results
    
    def save_results(self, filename=None):
        """Save test results to file"""
        if filename is None:
            filename = f"psycopg2_compatibility_{datetime.now().strftime('%Y%m%d_%H%M%S')}.json"
        
        with open(filename, 'w') as f:
            json.dump(self.test_results, f, indent=2)
        
        return filename
    
    def print_summary(self):
        """Print comprehensive summary"""
        print("\n" + "="*70)
        print("PSYCOPG2 COMPATIBILITY ANALYSIS SUMMARY")
        print("="*70)
        
        # System information
        print(f"🖥️  System: {self.system_info['system']} {self.system_info['machine']}")
        print(f"🐍 Python: {self.system_info['python_version']}")
        
        # Python environment
        py_env = self.test_results['python_environment']
        print(f"📦 Pip: {'✅' if py_env['pip_available'] else '❌'} {py_env.get('pip_version', 'N/A')}")
        
        # System dependencies
        sys_deps = self.test_results['system_dependencies']
        print(f"🔧 Build tools: {'✅' if sys_deps['build_tools'] else '❌'}")
        print(f"🗄️  PostgreSQL libs: {'✅' if sys_deps['postgresql_dev_libs'] else '❌'}")
        
        # Installation methods
        install_methods = self.test_results['installation_methods']
        print(f"\n📥 Installation Methods:")
        for method, info in install_methods.items():
            status_icon = {'LIKELY_SUCCESS': '✅', 'LIKELY_FAIL': '❌', 'ERROR': '⚠️', 'UNKNOWN': '❓'}
            print(f"   {status_icon.get(info['status'], '❓')} {method}: {info['status']}")
        
        # Architecture compatibility
        arch = self.test_results['architecture_compatibility']
        print(f"\n🏗️  Architecture: {arch['current_arch']}")
        print(f"   Wheels available: {'✅' if arch.get('wheels_available', False) else '❌'}")
        print(f"   Compilation needed: {'⚠️ YES' if arch.get('compilation_needed', False) else '✅ NO'}")
        
        # Recommendations
        recommendations = self.test_results['recommendations']
        primary_rec = next((r for r in recommendations if r['priority'] == 'PRIMARY'), None)
        if primary_rec:
            print(f"\n🎯 RECOMMENDED: {primary_rec['method']}")
            print(f"   Command: {primary_rec['command']}")
        
        print(f"\n📋 Total recommendations: {len(recommendations)}")
        print(f"🔧 Dockerfile optimizations: {len(self.test_results['dockerfile_optimizations'])}")

if __name__ == "__main__":
    tester = Psycopg2CompatibilityTester()
    results = tester.run_comprehensive_test()
    filename = tester.save_results()
    tester.print_summary()
    
    print(f"\n✅ Analysis completed. Detailed results saved to: {filename}")
    print("\n💡 Next steps:")
    print("1. Review the installation recommendations for your system")
    print("2. Test the recommended psycopg2 installation method")
    print("3. Use the optimized Dockerfiles for better compatibility")
    print("4. Run the actual Superset deployment to verify everything works")