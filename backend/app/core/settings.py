"""
Django settings for core project — Event Planner & Check-in SaaS Platform.
Backend stack: Django 5.2 LTS + django-tenants (schema-per-organizer) + DRF +
PostgreSQL + Celery + RabbitMQ.
"""

from pathlib import Path
from datetime import timedelta
from decouple import config, Csv
from kombu import Queue, Exchange

BASE_DIR = Path(__file__).resolve().parent.parent

# ------------------------------------------------------------------
# Security (all overridable via .env — see .env.example)
# ------------------------------------------------------------------
SECRET_KEY = config('SECRET_KEY', default='django-insecure-change-me-in-env')
DEBUG = config('DEBUG', default=True, cast=bool)
# Leading-dot hosts (e.g. .localhost) allow organizer subdomains like acme.localhost.
# 'web' is the docker-compose service name, needed for internal/healthcheck requests.
ALLOWED_HOSTS = config(
    'ALLOWED_HOSTS',
    default='localhost,127.0.0.1,web,.localhost',
    cast=Csv(),
)

# Host used for the public schema and as the suffix for tenant subdomains
# (acme.localhost when TENANT_BASE_DOMAIN=localhost).
TENANT_BASE_DOMAIN = config('TENANT_BASE_DOMAIN', default='localhost')

# ------------------------------------------------------------------
# Applications — django-tenants (schema-per-organizer)
# Public schema : platform Admin + tenant registry
# Tenant schema : Organizer/Staff users + events (isolated per Organizer)
#
# accounts/auth/admin/sessions/messages/staticfiles/rest_framework are
# listed in BOTH: this makes the public schema get these tables directly
# via `migrate_schemas --shared` (so /admin/ and Admin login work on the
# public domain immediately), while every Organizer's schema gets its own
# independent copies via the tenant migration loop. Django migrations are
# idempotent, so the public schema being touched by both paths is safe.
# ------------------------------------------------------------------
SHARED_APPS = (
    'django_tenants',
    'tenants',

    'django.contrib.contenttypes',
    'django.contrib.auth',
    'django.contrib.admin',
    'django.contrib.sessions',
    'django.contrib.messages',
    'django.contrib.staticfiles',

    'rest_framework',
    'rest_framework_simplejwt',
    'rest_framework_simplejwt.token_blacklist',
    'django_celery_results',

    'accounts',
    'integrations',
)

TENANT_APPS = (
    'django.contrib.contenttypes',
    'django.contrib.auth',
    'django.contrib.admin',
    'django.contrib.sessions',
    'django.contrib.messages',
    'django.contrib.staticfiles',

    'rest_framework',
    'rest_framework_simplejwt',
    'rest_framework_simplejwt.token_blacklist',  # required by BLACKLIST_AFTER_ROTATION below

    'accounts',
    'events',
    'guests',
    'sync',
    'notifications',
    'invitations',
)

INSTALLED_APPS = list(SHARED_APPS) + [app for app in TENANT_APPS if app not in SHARED_APPS]

TENANT_MODEL = 'tenants.Client'
TENANT_DOMAIN_MODEL = 'tenants.Domain'
PUBLIC_SCHEMA_NAME = 'public'
SHOW_PUBLIC_IF_NO_TENANT_FOUND = True

# Public domain (platform) vs organizer subdomain routing
PUBLIC_SCHEMA_URLCONF = 'core.urls_public'
ROOT_URLCONF = 'core.urls'

MIDDLEWARE = [
    'core.middleware.RequestLoggingMiddleware',
    'django_tenants.middleware.main.TenantMainMiddleware',
    'core.middleware.TenantIDHeaderMiddleware',
    'django.middleware.security.SecurityMiddleware',
    'django.contrib.sessions.middleware.SessionMiddleware',
    'django.middleware.common.CommonMiddleware',
    'django.middleware.csrf.CsrfViewMiddleware',
    'django.contrib.auth.middleware.AuthenticationMiddleware',
    'django.contrib.messages.middleware.MessageMiddleware',
    'django.middleware.clickjacking.XFrameOptionsMiddleware',
]

TEMPLATES = [
    {
        'BACKEND': 'django.template.backends.django.DjangoTemplates',
        'DIRS': [],
        'APP_DIRS': True,
        'OPTIONS': {
            'context_processors': [
                'django.template.context_processors.request',
                'django.contrib.auth.context_processors.auth',
                'django.contrib.messages.context_processors.messages',
            ],
        },
    },
]

WSGI_APPLICATION = 'core.wsgi.application'

# ------------------------------------------------------------------
# Database — PostgreSQL via django-tenants' schema-aware backend
# ------------------------------------------------------------------
DATABASES = {
    'default': {
        'ENGINE': 'django_tenants.postgresql_backend',
        'NAME': config('POSTGRES_DB', default='event_saas'),
        'USER': config('POSTGRES_USER', default='event_saas_user'),
        'PASSWORD': config('POSTGRES_PASSWORD', default='change-me'),
        'HOST': config('POSTGRES_HOST', default='db'),
        'PORT': config('POSTGRES_PORT', default='5432'),
    }
}

DATABASE_ROUTERS = ('django_tenants.routers.TenantSyncRouter',)

# ------------------------------------------------------------------
# Custom user model — role-based (admin / organizer / staff)
# ------------------------------------------------------------------
AUTH_USER_MODEL = 'accounts.User'

AUTH_PASSWORD_VALIDATORS = [
    {'NAME': 'django.contrib.auth.password_validation.UserAttributeSimilarityValidator'},
    {'NAME': 'django.contrib.auth.password_validation.MinimumLengthValidator'},
    {'NAME': 'django.contrib.auth.password_validation.CommonPasswordValidator'},
    {'NAME': 'django.contrib.auth.password_validation.NumericPasswordValidator'},
]

# ------------------------------------------------------------------
# OTP & Email Settings
# ------------------------------------------------------------------
OTP_VALIDITY_MINUTES = config('OTP_VALIDITY_MINUTES', default=10, cast=int)
OTP_MAX_ATTEMPTS = config('OTP_MAX_ATTEMPTS', default=5, cast=int)

EMAIL_BACKEND = 'django.core.mail.backends.smtp.EmailBackend'
EMAIL_HOST = config('EMAIL_HOST', default='smtp.gmail.com')
EMAIL_PORT = config('EMAIL_PORT', default=587, cast=int)
EMAIL_HOST_USER = config('EMAIL_HOST_USER', default='')
EMAIL_HOST_PASSWORD = config('EMAIL_HOST_PASSWORD', default='')
EMAIL_USE_TLS = config('EMAIL_USE_TLS', default=True, cast=bool)
DEFAULT_FROM_EMAIL = config('EMAIL_DEFAULT_FROM', default=EMAIL_HOST_USER)

# ------------------------------------------------------------------
# DRF + JWT
# ------------------------------------------------------------------
REST_FRAMEWORK = {
    'DEFAULT_AUTHENTICATION_CLASSES': (
        'accounts.authentication.TenantJWTAuthentication',
    ),
    'DEFAULT_PERMISSION_CLASSES': (
        'rest_framework.permissions.IsAuthenticated',
    ),
    'DEFAULT_PAGINATION_CLASS': 'rest_framework.pagination.PageNumberPagination',
    'PAGE_SIZE': 20,
    'DEFAULT_THROTTLE_RATES': {
        'invitations_preview': '30/min',
        'invitations_guest_card': '60/min',
        'account_deletion': '3/hour',
    },
}

SIMPLE_JWT = {
    'ACCESS_TOKEN_LIFETIME': timedelta(hours=8),   # gate staff work a full event day
    'REFRESH_TOKEN_LIFETIME': timedelta(days=7),
    'ROTATE_REFRESH_TOKENS': True,
    'BLACKLIST_AFTER_ROTATION': True,
}

# ------------------------------------------------------------------
# Celery + RabbitMQ (async WhatsApp sending, tenant provisioning, etc.)
# NOTE: Celery tasks run outside any HTTP request, so there's no Host
# header to resolve a tenant from. Any task that touches tenant data
# MUST wrap its DB work in `django_tenants.utils.schema_context(schema_name)`
# and be given the schema_name explicitly as a task argument.
# ------------------------------------------------------------------
CELERY_BROKER_URL = config(
    'CELERY_BROKER_URL',
    default='amqp://guest:guest@rabbitmq:5672//'
)
CELERY_RESULT_BACKEND = 'django-db'
CELERY_ACCEPT_CONTENT = ['json']
CELERY_TASK_SERIALIZER = 'json'
CELERY_RESULT_SERIALIZER = 'json'
CELERY_TIMEZONE = 'UTC'

# Durable Queues with Dead-Letter Exchange (DLX) for unhandled task crashes
notifications_exchange = Exchange('notifications', type='direct', durable=True)
dlx_exchange = Exchange('notifications.dlx', type='direct', durable=True)
whatsapp_exchange = Exchange('whatsapp', type='direct', durable=True)
whatsapp_dlx_exchange = Exchange('whatsapp.dlx', type='direct', durable=True)

CELERY_QUEUES = (
    Queue('default', Exchange('default', type='direct'), routing_key='default'),
    Queue(
        'notifications',
        notifications_exchange,
        routing_key='notifications',
        durable=True,
        queue_arguments={
            'x-dead-letter-exchange': 'notifications.dlx',
            'x-dead-letter-routing-key': 'notifications.dlq',
        },
    ),
    Queue('notifications.dlq', dlx_exchange, routing_key='notifications.dlq', durable=True),
    Queue(
        'whatsapp',
        whatsapp_exchange,
        routing_key='whatsapp',
        durable=True,
        queue_arguments={
            'x-dead-letter-exchange': 'whatsapp.dlx',
            'x-dead-letter-routing-key': 'whatsapp.dlq',
        },
    ),
    Queue('whatsapp.dlq', whatsapp_dlx_exchange, routing_key='whatsapp.dlq', durable=True),
)
CELERY_TASK_DEFAULT_QUEUE = 'default'
CELERY_TASK_DEFAULT_DELIVERY_MODE = 'persistent'
CELERY_ACKS_LATE = True
CELERY_TASK_REJECT_ON_WORKER_LOST = True

CELERY_TASK_ROUTES = {
    'notifications.tasks.*': {'queue': 'notifications'},
    'invitations.tasks.send_whatsapp_invitation_task': {'queue': 'whatsapp'},
    'invitations.tasks.process_whatsapp_webhook_task': {'queue': 'whatsapp'},
    'invitations.tasks.sweep_stuck_invitation_outbox_task': {'queue': 'whatsapp'},
    'invitations.tasks.dispatch_scheduled_campaigns_task': {'queue': 'whatsapp'},
    'invitations.tasks.dispatch_day_before_reminders_task': {'queue': 'whatsapp'},
    'invitations.tasks.cleanup_expired_invitation_assets_task': {'queue': 'whatsapp'},
    'invitations.tasks.cleanup_old_webhook_logs_task': {'queue': 'whatsapp'},
    'invitations.tasks.purge_expired_tombstones_task': {'queue': 'whatsapp'},
}

CELERY_BEAT_SCHEDULE = {
    'rsvp-digest-periodic': {
        'task': 'notifications.tasks.rsvp_digest_periodic_task',
        'schedule': timedelta(minutes=config('RSVP_DIGEST_INTERVAL_MINUTES', default=15, cast=int)),
    },
    'cleanup-old-notifications-daily': {
        'task': 'notifications.tasks.cleanup_old_notifications_task',
        'schedule': timedelta(days=1),
    },
    'sweep-stuck-deliveries-every-minute': {
        'task': 'notifications.tasks.sweep_stuck_deliveries_task',
        'schedule': timedelta(minutes=1),
    },
    'sweep-stuck-invitation-outbox-every-minute': {
        'task': 'invitations.tasks.sweep_stuck_invitation_outbox_task',
        'schedule': timedelta(minutes=1),
    },
    'dispatch-scheduled-invitation-campaigns-every-minute': {
        'task': 'invitations.tasks.dispatch_scheduled_campaigns_task',
        'schedule': timedelta(minutes=1),
    },
    'dispatch-day-before-reminders-hourly': {
        'task': 'invitations.tasks.dispatch_day_before_reminders_task',
        'schedule': timedelta(hours=1),
    },
    'send-event-reminders-periodic': {
        'task': 'events.tasks.send_event_reminders_task',
        'schedule': timedelta(minutes=config('EVENT_REMINDERS_INTERVAL_MINUTES', default=15, cast=int)),
    },
    'cleanup-expired-invitation-assets-daily': {
        'task': 'invitations.tasks.cleanup_expired_invitation_assets_task',
        'schedule': timedelta(days=1),
    },
    'cleanup-old-webhook-logs-daily': {
        'task': 'invitations.tasks.cleanup_old_webhook_logs_task',
        'schedule': timedelta(days=1),
    },
    'purge-expired-tombstones-daily': {
        'task': 'invitations.tasks.purge_expired_tombstones_task',
        'schedule': timedelta(days=1),
    },
    'process-account-deletions-hourly': {
        'task': 'tenants.tasks.process_account_deletions',
        'schedule': timedelta(hours=1),
    },
}

ACCOUNT_DELETION_GRACE_DAYS = config('ACCOUNT_DELETION_GRACE_DAYS', default=7, cast=int)
ACCOUNT_DELETION_MAX_ATTEMPTS = config('ACCOUNT_DELETION_MAX_ATTEMPTS', default=5, cast=int)

# Push Notification Outbox & Retry Configuration
PUSH_MAX_RETRIES = config('PUSH_MAX_RETRIES', default=5, cast=int)
PUSH_RETRY_SCHEDULE_SECONDS = [5, 10, 30, 60, 300]
NOTIFICATION_DELIVERY_RETENTION_DAYS = config('NOTIFICATION_DELIVERY_RETENTION_DAYS', default=30, cast=int)

# WhatsApp / MARASAM Messaging Configuration (Placeholder until WAAPI/WABA assigned)
WHATSAPP_PROVIDER = config('WHATSAPP_PROVIDER', default='placeholder')
WHATSAPP_ALLOW_PLACEHOLDER_FALLBACK = config('WHATSAPP_ALLOW_PLACEHOLDER_FALLBACK', default=True, cast=bool)
WHATSAPP_CLOUD_GRAPH_VERSION = config('WHATSAPP_CLOUD_GRAPH_VERSION', default='v21.0')
WHATSAPP_PHONE_NUMBER_ID = config('WHATSAPP_PHONE_NUMBER_ID', default='')
WHATSAPP_WABA_ID = config('WHATSAPP_WABA_ID', default='')
WHATSAPP_ACCESS_TOKEN = config('WHATSAPP_ACCESS_TOKEN', default='')
WHATSAPP_VERIFY_TOKEN = config('WHATSAPP_VERIFY_TOKEN', default='guestflow-wa-verify-placeholder')
WHATSAPP_APP_SECRET = config('WHATSAPP_APP_SECRET', default='')
WHATSAPP_DEFAULT_TEMPLATE_NAME = config('WHATSAPP_DEFAULT_TEMPLATE_NAME', default='marasam_invitation_rsvp')
WHATSAPP_DEFAULT_TEMPLATE_LANG = config('WHATSAPP_DEFAULT_TEMPLATE_LANG', default='ar')
WHATSAPP_MAX_RETRIES = config('WHATSAPP_MAX_RETRIES', default=5, cast=int)
WHATSAPP_RETRY_SCHEDULE_SECONDS = [10, 30, 120, 300, 900]
WHATSAPP_PACING_SECONDS = config('WHATSAPP_PACING_SECONDS', default=1.5, cast=float)
WHATSAPP_ENFORCE_QUIET_HOURS = config('WHATSAPP_ENFORCE_QUIET_HOURS', default=True, cast=bool)
WHATSAPP_WEBHOOK_REPLAY_WINDOW_SECONDS = config('WHATSAPP_WEBHOOK_REPLAY_WINDOW_SECONDS', default=300, cast=int)
WHATSAPP_DEFAULT_REMINDER_TEMPLATE_NAME = config(
    'WHATSAPP_DEFAULT_REMINDER_TEMPLATE_NAME',
    default='marasam_event_reminder',
)
WHATSAPP_TEMPLATE_UNIT_COST_USD = config('WHATSAPP_TEMPLATE_UNIT_COST_USD', default=0.035, cast=float)
WHATSAPP_ERROR_SPIKE_RATE = config('WHATSAPP_ERROR_SPIKE_RATE', default=0.15, cast=float)
INVITATION_ASSET_RETENTION_DAYS = config('INVITATION_ASSET_RETENTION_DAYS', default=30, cast=int)
WEBHOOK_INBOX_RETENTION_DAYS = config('WEBHOOK_INBOX_RETENTION_DAYS', default=30, cast=int)
TOMBSTONE_RETENTION_DAYS = config('TOMBSTONE_RETENTION_DAYS', default=30, cast=int)

# ------------------------------------------------------------------
# Internationalization
# ------------------------------------------------------------------
LANGUAGE_CODE = 'ar'
TIME_ZONE = 'UTC'
USE_I18N = True
USE_TZ = True

# ------------------------------------------------------------------
# Static files
# ------------------------------------------------------------------
STATIC_URL = 'static/'
STATIC_ROOT = BASE_DIR / 'staticfiles'
MEDIA_URL = '/media/'
MEDIA_ROOT = BASE_DIR / 'media'

DEFAULT_AUTO_FIELD = 'django.db.models.BigAutoField'

# ------------------------------------------------------------------
# Logging (ensure Docker captures logs to stdout)
# Default log level is INFO; override via LOG_LEVEL in .env.
# Set LOG_LEVEL=DEBUG in dev for full SQL/django.db queries (verbose).
# ------------------------------------------------------------------
LOG_LEVEL = config('LOG_LEVEL', default='INFO').upper()
_SQL_DEBUG = config('LOG_SQL', default=False, cast=bool)

LOGGING = {
    'version': 1,
    'disable_existing_loggers': False,
    'formatters': {
        'console': {
            'format': '[%(asctime)s] %(levelname)s [%(name)s:%(lineno)s] %(message)s',
        },
        'jsonish': {
            'format': '[%(asctime)s] %(levelname)s [%(name)s:%(lineno)s] %(message)s',
        },
    },
    'filters': {
        'redact_sensitive': {
            '()': 'integrations.redaction.SensitiveDataFilter',
        },
    },
    'handlers': {
        'console': {
            'class': 'logging.StreamHandler',
            'stream': 'ext://sys.stdout',
            'formatter': 'console',
            'filters': ['redact_sensitive'],
        },
        'console_stderr': {
            'class': 'logging.StreamHandler',
            'stream': 'ext://sys.stderr',
            'formatter': 'console',
            'filters': ['redact_sensitive'],
        },
    },
    'root': {
        'handlers': ['console'],
        'level': LOG_LEVEL,
    },
    'loggers': {
        'core.requests': {
            'handlers': ['console'],
            'level': 'DEBUG',
            'propagate': False,
        },
        'django': {
            'handlers': ['console'],
            'level': LOG_LEVEL,
            'propagate': False,
        },
        'django.request': {
            'handlers': ['console'],
            'level': 'DEBUG',
            'propagate': False,
        },
        'django.security.*': {
            'handlers': ['console_stderr'],
            'level': 'WARNING',
            'propagate': False,
        },
        'django.db.backends': {
            'handlers': ['console'],
            'level': 'DEBUG' if _SQL_DEBUG else 'WARNING',
            'propagate': False,
        },
        'rest_framework': {
            'handlers': ['console'],
            'level': LOG_LEVEL,
            'propagate': False,
        },
        'gunicorn.error': {
            'handlers': ['console'],
            'level': LOG_LEVEL,
            'propagate': False,
        },
        'gunicorn.access': {
            'handlers': ['console'],
            'level': 'INFO',
            'propagate': False,
        },
        'celery': {
            'handlers': ['console'],
            'level': LOG_LEVEL,
            'propagate': False,
        },
        'accounts': {
            'handlers': ['console'],
            'level': LOG_LEVEL,
            'propagate': False,
        },
        'events': {
            'handlers': ['console'],
            'level': LOG_LEVEL,
            'propagate': False,
        },
        'invitations': {
            'handlers': ['console'],
            'level': LOG_LEVEL,
            'propagate': False,
        },
        'integrations': {
            'handlers': ['console'],
            'level': LOG_LEVEL,
            'propagate': False,
        },
        'tenants': {
            'handlers': ['console'],
            'level': LOG_LEVEL,
            'propagate': False,
        },
        'notifications': {
            'handlers': ['console'],
            'level': LOG_LEVEL,
            'propagate': False,
        },
    },
}

# ------------------------------------------------------------------
# Firebase Cloud Messaging & Notifications
# ------------------------------------------------------------------
FCM_ENABLED = config('FCM_ENABLED', default=False, cast=bool)
FIREBASE_CREDENTIALS_PATH = config('FIREBASE_CREDENTIALS_PATH', default='')
FCM_BATCH_SIZE = config('FCM_BATCH_SIZE', default=500, cast=int)
NOTIFICATION_RETENTION_DAYS = config('NOTIFICATION_RETENTION_DAYS', default=30, cast=int)
RSVP_DIGEST_INTERVAL_MINUTES = config('RSVP_DIGEST_INTERVAL_MINUTES', default=15, cast=int)

# ------------------------------------------------------------------
# Google OAuth 2.0 Credentials (Organizers Only)
# ------------------------------------------------------------------
GOOGLE_WEB_CLIENT_ID = config('GOOGLE_WEB_CLIENT_ID', default='')
GOOGLE_CLIENT_SECRET = config('GOOGLE_CLIENT_SECRET', default='')
