# Superset Configuration
import os

# Security
SECRET_KEY = 's09YVThN0S1ECINDBfTrS3O89_0APaP9JVeYeB-AHIFIO5UO5WCyc9Uc'
WTF_CSRF_ENABLED = True

# Database Configuration  
SQLALCHEMY_DATABASE_URI = 'postgresql://admin:admin@postgres_db:5432/postgres'

# Feature Flags
FEATURE_FLAGS = {
    "ENABLE_TEMPLATE_PROCESSING": True,
}

# Cache Configuration
CACHE_CONFIG = {
    'CACHE_TYPE': 'simple',
}

# Async queries
class CeleryConfig(object):
    BROKER_URL = 'redis://localhost:6379/0'
    CELERY_IMPORTS = ('superset.sql_lab', )
    CELERY_RESULT_BACKEND = 'redis://localhost:6379/0'
    CELERYD_LOG_LEVEL = 'DEBUG'
    CELERYD_PREFETCH_MULTIPLIER = 10
    CELERY_ACKS_LATE = True

CELERY_CONFIG = CeleryConfig

# Email configuration (optional)
SMTP_HOST = 'localhost'
SMTP_STARTTLS = True
SMTP_SSL = False
SMTP_USER = 'superset'
SMTP_PORT = 25
SMTP_PASSWORD = 'superset'
SMTP_MAIL_FROM = 'superset@superset.com'