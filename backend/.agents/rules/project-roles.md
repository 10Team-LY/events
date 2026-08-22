# Project Roles & Blueprint Guidelines

## 1. Blueprint Reference
- **Source of Truth**: ALWAYS read the `doc/project-blueprint.md` and `doc/API_DOCUMENTS.md` files before answering, planning, or analyzing the project.
- **Minimizing Directory Scans**: Do not read or scan the entire project directory unless explicitly requested; rely on the blueprint and API documentation.

## 2. Documentation Maintenance Rule (CRITICAL)
- **Always Keep Up-to-Date**: Whenever any API endpoint, URL route, model, serializer, or architectural component is created, updated, or deleted, you MUST immediately update `doc/API_DOCUMENTS.md` and `doc/project-blueprint.md` to reflect the changes.
- **Completeness**: API documentation in `doc/API_DOCUMENTS.md` must maintain accurate endpoints, HTTP methods, authentication/permission requirements, sample request payloads, and response structures.

## 3. Docker Logging Visibility
- **Always ensure visibility**: When configuring Docker containers, ensure that all relevant logs (Django server logs, Gunicorn access/error logs, and Celery task logs, Management commands) are explicitly routed to stdout/stderr.
- **Gunicorn flags**: Always use `--access-logfile - --error-logfile - --log-level info` in Gunicorn commands so `docker-compose logs` captures requests.
- **Django logging**: Ensure `LOGGING` in `settings.py` is configured with a `StreamHandler` to output `INFO` and higher logs to the console.
