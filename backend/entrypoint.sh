#!/bin/sh
set -e

# Run database migrations
echo "==> Running database migrations..."
python manage.py migrate --noinput

# Run idempotent superuser creation
echo "==> Initializing default admin superuser..."
python manage.py init_admin

# Execute the passed container command (e.g. gunicorn / celery)
echo "==> Starting application..."
exec "$@"
