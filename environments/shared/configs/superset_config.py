"""
Universal Superset Configuration
Automatically adapts to development, staging, and production environments
Based on environment variables
"""

import os
from flask_caching.backends.rediscache import RedisCache

# Get environment from environment variable
ENVIRONMENT = os.environ.get('ENVIRONMENT', 'development')

# Environment-specific configurations
ENV_CONFIG = {
    'development': {
        'row_limit': 5000,
        'timeout': 60,
        'log_level': 'DEBUG',
        'load_examples': True,
        'csrf_enabled': False,
        'talisman_enabled': False,
        'cache_timeout': 300,
        'results_timeout': 3600,
        'custom_css_suffix': '[DEV]',
        'custom_css_color': '#ff6b6b'
    },
    'staging': {
        'row_limit': 10000,
        'timeout': 120,
        'log_level': 'INFO',
        'load_examples': False,
        'csrf_enabled': True,
        'talisman_enabled': True,
        'cache_timeout': 600,
        'results_timeout': 3600,
        'custom_css_suffix': '[STAGING]',
        'custom_css_color': '#ffa500'
    },
    'production': {
        'row_limit': 50000,
        'timeout': 300,
        'log_level': 'ERROR',
        'load_examples': False,
        'csrf_enabled': True,
        'talisman_enabled': True,
        'cache_timeout': 3600,
        'results_timeout': 7200,
        'custom_css_suffix': '[PRODUCTION]',
        'custom_css_color': '#28a745'
    }
}

# Get current environment config
current_config = ENV_CONFIG.get(ENVIRONMENT, ENV_CONFIG['development'])

# Basic Configuration
ROW_LIMIT = current_config['row_limit']
SUPERSET_WEBSERVER_PORT = 8088
SUPERSET_WEBSERVER_TIMEOUT = current_config['timeout']

# Database Configuration (from environment variables)
POSTGRES_USER = os.environ.get('POSTGRES_USER', 'dev_admin')
POSTGRES_PASSWORD = os.environ.get('POSTGRES_PASSWORD', 'dev_password')
POSTGRES_HOST = os.environ.get('POSTGRES_HOST', f'postgres_db_{ENVIRONMENT}')
POSTGRES_PORT = os.environ.get('POSTGRES_PORT', '5432')
POSTGRES_DB = os.environ.get('POSTGRES_DB', f'datastack_{ENVIRONMENT}')

SQLALCHEMY_DATABASE_URI = f'postgresql://{POSTGRES_USER}:{POSTGRES_PASSWORD}@{POSTGRES_HOST}:{POSTGRES_PORT}/{POSTGRES_DB}'

# Redis Configuration (from environment variables)
REDIS_HOST = os.environ.get('REDIS_HOST', f'redis_{ENVIRONMENT}')
REDIS_PORT = int(os.environ.get('REDIS_PORT', 6379))
REDIS_PASSWORD = os.environ.get('REDIS_PASSWORD', '')
REDIS_DB = 0

# Cache Configuration
CACHE_CONFIG = {
    'CACHE_TYPE': 'RedisCache',
    'CACHE_DEFAULT_TIMEOUT': current_config['cache_timeout'],
    'CACHE_KEY_PREFIX': f'superset_{ENVIRONMENT}_',
    'CACHE_REDIS_HOST': REDIS_HOST,
    'CACHE_REDIS_PORT': REDIS_PORT,
    'CACHE_REDIS_DB': REDIS_DB,
}

# Add Redis password if provided
if REDIS_PASSWORD:
    CACHE_CONFIG['CACHE_REDIS_PASSWORD'] = REDIS_PASSWORD

# Results Backend
results_backend_config = {
    'host': REDIS_HOST,
    'port': REDIS_PORT,
    'db': 1,
    'key_prefix': f'superset_{ENVIRONMENT}_results_',
    'default_timeout': current_config['results_timeout']
}

if REDIS_PASSWORD:
    results_backend_config['password'] = REDIS_PASSWORD

RESULTS_BACKEND = RedisCache(**results_backend_config)

# Security Configuration (Environment-dependent)
SECRET_KEY = os.environ.get('SUPERSET_SECRET_KEY', f'{ENVIRONMENT}-secret-key-change-in-prod')
WTF_CSRF_ENABLED = current_config['csrf_enabled']
TALISMAN_ENABLED = current_config['talisman_enabled']

# Environment-specific security settings
if ENVIRONMENT == 'production':
    WTF_CSRF_TIME_LIMIT = 3600
    PERMANENT_SESSION_LIFETIME = 86400  # 24 hours
    SESSION_COOKIE_SECURE = True
    SESSION_COOKIE_HTTPONLY = True
    SESSION_COOKIE_SAMESITE = 'Lax'

# Feature Flags (Progressive by environment)
base_features = {
    'DASHBOARD_NATIVE_FILTERS': True,
    'DASHBOARD_CROSS_FILTERS': True,
    'EMBEDDABLE_CHARTS': True,
    'ESCAPE_MARKDOWN_HTML': True,
}

if ENVIRONMENT == 'development':
    FEATURE_FLAGS = {
        **base_features,
        'ENABLE_TEMPLATE_PROCESSING': True,
        'ALERT_REPORTS': False,
    }
elif ENVIRONMENT == 'staging':
    FEATURE_FLAGS = {
        **base_features,
        'ENABLE_TEMPLATE_PROCESSING': True,
        'ALERT_REPORTS': True,
        'DASHBOARD_RBAC': True,
        'ENABLE_EXPLORE_DRAG_AND_DROP': True,
    }
else:  # production
    FEATURE_FLAGS = {
        **base_features,
        'ENABLE_TEMPLATE_PROCESSING': False,  # Disabled for security
        'ALERT_REPORTS': True,
        'DASHBOARD_RBAC': True,
        'ENABLE_EXPLORE_DRAG_AND_DROP': True,
        'GLOBAL_ASYNC_QUERIES': True,
        'VERSIONED_EXPORT': True,
    }

# Logging Configuration
ENABLE_TIME_ROTATE = True
LOG_LEVEL = current_config['log_level']
LOG_FORMAT = '%(asctime)s:%(levelname)s:%(name)s:%(message)s'
ENABLE_CHUNK_ENCODING = False

# Email Configuration (Environment-dependent)
SMTP_HOST = os.environ.get('SMTP_HOST', 'localhost')
SMTP_USER = os.environ.get('SMTP_USER', f'superset@{ENVIRONMENT}.local')
SMTP_PASSWORD = os.environ.get('SMTP_PASSWORD', '')
SMTP_PORT = int(os.environ.get('SMTP_PORT', 587))
SMTP_MAIL_FROM = os.environ.get('SMTP_MAIL_FROM', f'superset@{ENVIRONMENT}.local')

if ENVIRONMENT == 'development':
    SMTP_STARTTLS = False
    SMTP_SSL = False
    EMAIL_NOTIFICATIONS = False
else:
    SMTP_STARTTLS = True
    SMTP_SSL = False
    EMAIL_NOTIFICATIONS = True

# Load Examples (only in development)
SUPERSET_LOAD_EXAMPLES = current_config['load_examples']

# Performance Configuration
SQLLAB_TIMEOUT = current_config['timeout'] * 10  # 10x webserver timeout
SQLLAB_DEFAULT_DBID = None

# Authentication Configuration
AUTH_TYPE = 1  # Database authentication
AUTH_USER_REGISTRATION = ENVIRONMENT == 'development'  # Only allow in dev
AUTH_USER_REGISTRATION_ROLE = 'Public' if ENVIRONMENT == 'development' else None

# SQL Lab Configuration (Progressive limits)
if ENVIRONMENT == 'development':
    SQLLAB_CTAS_NO_LIMIT = True
    SQL_MAX_ROW = 100000
elif ENVIRONMENT == 'staging':
    SQLLAB_CTAS_NO_LIMIT = True
    SQL_MAX_ROW = 500000
else:  # production
    SQLLAB_CTAS_NO_LIMIT = False
    SQL_MAX_ROW = 1000000

SQLLAB_QUERY_COST_ESTIMATE_ENABLED = ENVIRONMENT != 'development'
SQLLAB_QUERY_COST_ESTIMATE_TIMEOUT = 10

# Dashboard Configuration
DASHBOARD_AUTO_REFRESH_MODE = "fetch"

if ENVIRONMENT == 'development':
    DASHBOARD_AUTO_REFRESH_INTERVALS = [
        [0, "Don't refresh"],
        [10, "10 seconds"],
        [30, "30 seconds"],
        [60, "1 minute"],
        [300, "5 minutes"],
    ]
else:
    DASHBOARD_AUTO_REFRESH_INTERVALS = [
        [0, "Don't refresh"],
        [300, "5 minutes"],
        [600, "10 minutes"],
        [1800, "30 minutes"],
        [3600, "1 hour"],
    ]

# Security Headers (Production only)
if ENVIRONMENT == 'production':
    TALISMAN_CONFIG = {
        "force_https": True,
        "strict_transport_security": True,
        "strict_transport_security_max_age": 31536000,
        "content_security_policy": {
            "default-src": ["'self'"],
            "img-src": ["'self'", "data:", "blob:", "https:"],
            "worker-src": ["'self'", "blob:"],
            "connect-src": ["'self'", "wss:", "https:"],
            "object-src": "'none'",
            "style-src": ["'self'", "'unsafe-inline'"],
            "script-src": ["'self'"],
            "frame-ancestors": ["'none'"],
        },
        "referrer_policy": "strict-origin-when-cross-origin",
    }
elif ENVIRONMENT == 'staging':
    TALISMAN_CONFIG = {
        "force_https": False,
        "content_security_policy": {
            "default-src": ["'self'"],
            "img-src": ["'self'", "data:", "blob:"],
            "worker-src": ["'self'", "blob:"],
            "connect-src": ["'self'", "ws:", "wss:"],
            "object-src": "'none'",
            "style-src": ["'self'", "'unsafe-inline'"],
            "script-src": ["'self'", "'unsafe-inline'", "'unsafe-eval'"],
        }
    }

# Database Connection Pool (Environment-dependent)
if ENVIRONMENT == 'development':
    SQLALCHEMY_ENGINE_OPTIONS = {
        'pool_pre_ping': True,
        'pool_recycle': 300,
        'pool_size': 5,
        'max_overflow': 10
    }
elif ENVIRONMENT == 'staging':
    SQLALCHEMY_ENGINE_OPTIONS = {
        'pool_pre_ping': True,
        'pool_recycle': 300,
        'pool_size': 10,
        'max_overflow': 20
    }
else:  # production
    SQLALCHEMY_ENGINE_OPTIONS = {
        'pool_pre_ping': True,
        'pool_recycle': 300,
        'pool_size': 20,
        'max_overflow': 40,
        'pool_timeout': 30,
        'pool_reset_on_return': 'commit',
    }

# Security and Middleware
ENABLE_PROXY_FIX = ENVIRONMENT != 'development'
PUBLIC_ROLE_LIKE_GAMMA = ENVIRONMENT == 'development'

# CORS Configuration (Development only)
if ENVIRONMENT == 'development':
    ENABLE_CORS = True
    CORS_OPTIONS = {
        'supports_credentials': True,
        'allow_headers': [
            'X-CSRFToken', 'Content-Type', 'Origin', 'X-Requested-With',
            'Accept', 'Authorization', 'Cache-Control'
        ],
        'resources': {
            '/api/*': {'origins': '*'},
            '/superset/csrf_token/': {'origins': '*'}
        }
    }

# Upload Configuration
UPLOAD_FOLDER = '/tmp/superset_uploads/'
UPLOAD_CHUNK_SIZE = 4096

if ENVIRONMENT == 'production':
    ALLOWED_EXTENSIONS = {'csv', 'tsv', 'txt'}
    MAX_CONTENT_LENGTH = 100 * 1024 * 1024  # 100MB

# Celery Configuration (Staging and Production)
if ENVIRONMENT in ['staging', 'production']:
    class CeleryConfig:
        broker_url = f'redis://{":" + REDIS_PASSWORD + "@" if REDIS_PASSWORD else ""}{REDIS_HOST}:{REDIS_PORT}/2'
        result_backend = f'redis://{":" + REDIS_PASSWORD + "@" if REDIS_PASSWORD else ""}{REDIS_HOST}:{REDIS_PORT}/3'
        worker_log_level = LOG_LEVEL
        worker_prefetch_multiplier = 1 if ENVIRONMENT == 'staging' else 4
        task_acks_late = ENVIRONMENT == 'production'
        
        if ENVIRONMENT == 'production':
            task_reject_on_worker_lost = True
            task_routes = {
                'sql_lab.get_sql_results': {'queue': 'sql_lab'},
                'email_reports.send': {'queue': 'email'},
                'cache_warmup': {'queue': 'cache'},
            }
            
        task_annotations = {
            'sql_lab.get_sql_results': {
                'rate_limit': '100/s' if ENVIRONMENT == 'staging' else '50/s',
                'time_limit': 600 if ENVIRONMENT == 'staging' else 1800,
                'soft_time_limit': 540 if ENVIRONMENT == 'staging' else 1500,
            },
            'email_reports.send': {
                'rate_limit': '1/s' if ENVIRONMENT == 'staging' else '10/m',
                'time_limit': 120 if ENVIRONMENT == 'staging' else 300,
                'soft_time_limit': 150 if ENVIRONMENT == 'staging' else 240,
            }
        }

    CELERY_CONFIG = CeleryConfig

# Cache Configurations with Redis
def create_redis_cache_config(db_num, key_prefix, timeout):
    config = {
        'CACHE_TYPE': 'RedisCache',
        'CACHE_DEFAULT_TIMEOUT': timeout,
        'CACHE_KEY_PREFIX': f'superset_{ENVIRONMENT}_{key_prefix}_',
        'CACHE_REDIS_HOST': REDIS_HOST,
        'CACHE_REDIS_PORT': REDIS_PORT,
        'CACHE_REDIS_DB': db_num,
    }
    if REDIS_PASSWORD:
        config['CACHE_REDIS_PASSWORD'] = REDIS_PASSWORD
    return config

# Thumbnail Cache
THUMBNAIL_CACHE_CONFIG = create_redis_cache_config(
    4, 
    'thumbnails', 
    86400 if ENVIRONMENT == 'development' else 259200  # 1 day dev, 3 days staging/prod
)

# Data Cache
DATA_CACHE_CONFIG = create_redis_cache_config(
    5, 
    'data', 
    86400 if ENVIRONMENT == 'development' else 259200  # 1 day dev, 3 days staging/prod
)

# Filter State Cache
FILTER_STATE_CACHE_CONFIG = create_redis_cache_config(
    6, 
    'filter', 
    86400  # 24 hours for all environments
)

# Explore Form Data Cache
EXPLORE_FORM_DATA_CACHE_CONFIG = create_redis_cache_config(
    7, 
    'explore', 
    86400  # 24 hours for all environments
)

# Rate Limiting (Production only)
if ENVIRONMENT == 'production':
    RATELIMIT_ENABLED = True
    RATELIMIT_STORAGE_URI = f'redis://{":" + REDIS_PASSWORD + "@" if REDIS_PASSWORD else ""}{REDIS_HOST}:{REDIS_PORT}/8'

# Custom CSS with Environment Badge
CUSTOM_CSS = f"""
.navbar-brand {{
    font-weight: bold;
}}
.navbar-brand::after {{
    content: " {current_config['custom_css_suffix']}";
    color: {current_config['custom_css_color']};
    font-size: 0.8em;
    font-weight: {'bold' if ENVIRONMENT == 'production' else 'normal'};
}}
"""

# Debug settings
DEBUG = ENVIRONMENT == 'development'
FLASK_USE_RELOAD = ENVIRONMENT == 'development'

# Webdriver Configuration (for screenshots and reports)
SUPERSET_CONTAINER_NAME = f'superset_{ENVIRONMENT}'
WEBDRIVER_BASEURL = f"http://{SUPERSET_CONTAINER_NAME}:8088/"

if ENVIRONMENT == 'development':
    WEBDRIVER_BASEURL_USER_FRIENDLY = f"http://localhost:8089/"
elif ENVIRONMENT == 'staging':
    WEBDRIVER_BASEURL_USER_FRIENDLY = f"http://localhost:8090/"
else:  # production
    WEBDRIVER_BASEURL_USER_FRIENDLY = os.environ.get('EXTERNAL_URL', 'https://analytics.yourcompany.com/')

# Alert and Report Configuration
if ENVIRONMENT != 'development':
    ALERT_MINIMUM_INTERVAL = 900 if ENVIRONMENT == 'staging' else 3600  # 15 min staging, 1 hour prod
    EMAIL_PAGE_RENDER_WAIT = 30 if ENVIRONMENT == 'staging' else 60
    EMAIL_ASYNC_TIME_LIMIT_SEC = 600 if ENVIRONMENT == 'staging' else 1800
    SCREENSHOT_LOCATE_WAIT = 15 if ENVIRONMENT == 'staging' else 30
    SCREENSHOT_LOAD_WAIT = 30 if ENVIRONMENT == 'staging' else 60