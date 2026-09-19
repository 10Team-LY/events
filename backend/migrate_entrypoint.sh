#!/bin/sh
set -e

echo "==> Waiting for PostgreSQL..."
while ! pg_isready -h ${POSTGRES_HOST:-db} -p ${POSTGRES_PORT:-5432} -U ${POSTGRES_USER:-event_saas_user} > /dev/null 2>&1; do
    echo "    PostgreSQL is unavailable - sleeping"
    sleep 1
done
echo "    PostgreSQL is up!"

# Generate migration files ONLY in dev environments (opt-in).
# In production, migrations MUST be committed to git — never auto-generated at deploy time.
if [ "${RUN_MAKEMIGRATIONS:-false}" = "true" ]; then
    echo "==> Generating migration files (dev mode)..."
    python manage.py makemigrations --noinput
fi

echo "==> Migrating shared (public) schema..."
python manage.py migrate_schemas --shared --noinput

echo "==> Ensuring public tenant + domains exist..."
python manage.py create_public_tenant

echo "==> Migrating all tenant schemas..."
python manage.py migrate_schemas --noinput

echo "==> Initializing default admin superuser (public schema)..."
python manage.py init_admin

echo "==> Initializing test organizer..."
python manage.py init_organizer

echo "==> Migration complete!"
