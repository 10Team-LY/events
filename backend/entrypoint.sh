#!/bin/sh
set -e

# Send setup output immediately so docker compose logs show boot progress.
echo "==> Running database migrations..."
python manage.py migrate --noinput

echo "==> Initializing default admin superuser..."
python manage.py init_admin

echo "==> Starting application..."
exec "$@"
