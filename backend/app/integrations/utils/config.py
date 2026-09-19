import os
from django.conf import settings

class IntegrationConfig:
    @staticmethod
    def get_email_config():
        return {
            'host': getattr(settings, 'EMAIL_HOST', 'smtp.gmail.com'),
            'port': getattr(settings, 'EMAIL_PORT', 587),
            'username': getattr(settings, 'EMAIL_HOST_USER', ''),
            'password': getattr(settings, 'EMAIL_HOST_PASSWORD', ''),
            'use_tls': getattr(settings, 'EMAIL_USE_TLS', True),
            'default_from': getattr(settings, 'DEFAULT_FROM_EMAIL', 'noreply@eventsapp.com')
        }
