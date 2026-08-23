#!/bin/sh
set -e

# Wait for PostgreSQL to become available
echo "==> Waiting for PostgreSQL..."
while ! pg_isready -h ${POSTGRES_HOST:-db} -p ${POSTGRES_PORT:-5432} -U ${POSTGRES_USER:-event_saas_user} > /dev/null 2>&1; do
    echo "    PostgreSQL is unavailable - sleeping"
    sleep 1
done
echo "    PostgreSQL is up!"

# # Run migrations for shared apps and all tenant schemas
# echo "==> Running migrations across all tenant schemas..."
# python manage.py migrate_schemas --shared
# python manage.py migrate_schemas

# # Create or ensure default admin superuser exists
# echo "==> Initializing default admin superuser..."
# python manage.py init_admin

# # Start the main container command (e.g., gunicorn or celery)
echo "==> Starting application..."
exec "$@"
