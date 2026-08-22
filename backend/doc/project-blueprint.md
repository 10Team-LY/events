# GuestFlow v1 - Project Blueprint

## 1. Overview
GuestFlow is a cloud-based SaaS platform for event management and digital invitations. It digitizes the event lifecycle with digital RSVPs, QR-based check-ins, and a mobile app for gate staff (Offline-First).

## 2. Architecture & Tech Stack
- **Backend:** Python 3.12, Django 5.2 LTS, Django REST Framework (DRF), SimpleJWT
- **Database:** PostgreSQL 16
- **Task Queue & Broker:** Celery 5.6 + RabbitMQ 3.13
- **Web Server:** Gunicorn
- **Frontend (Web):** Next.js + Tailwind CSS
- **Mobile App:** Flutter (Offline-First with local SQLite cache & sync)
- **Infrastructure:** Docker & Docker Compose

## 3. Project Structure
```
Backend/
├── app/
│   ├── core/                  # Project config, settings, WSGI, ASGI, Celery
│   ├── accounts/              # Custom User (Admin, Organizer, Staff), Auth & JWT
│   ├── events/                # Events, Tables, Guests, QR Tokens, CheckInLogs
│   └── manage.py
├── doc/
│   ├── PRD.md
│   ├── PRODUCT_OVERVIEW.md
│   ├── project-blueprint.md   # System architecture & current state
│   └── API_DOCUMENTS.md       # API endpoints, request/response reference
├── docker-compose.yaml
├── Dockerfile
├── requirements.txt
└── .env
```

## 4. Current State & Implemented Modules
- **Docker Infrastructure:** Fully configured and verified (`web`, `celery_worker`, `db`, `rabbitmq`). `entrypoint.sh` is installed at `/entrypoint.sh` (outside the `./app:/app` bind mount) so web/celery still boot and emit logs. Gunicorn writes access/error logs to stdout (`--access-logfile - --error-logfile - --capture-output`). Django `LOGGING` uses a `StreamHandler` to stdout.
- **Automated Superuser Setup:**
  - Idempotent management command `python manage.py init_admin` reads `DJANGO_SUPERUSER_*` from `.env` and provisions/refreshes the `admin` role platform account on every container boot.
- **Authentication & Accounts (`accounts` app):**
  - Custom `User` model supporting roles: `admin`, `organizer`, `staff`.
  - JWT Authentication via `CustomTokenObtainPairView` (includes roles in token payload).
  - User CRUD endpoints with role-based scoping in `UserViewSet`.
- **Events & Gate Check-in (`events` app):**
  - Models: `Event`, `Table`, `Guest` (with unique `qr_token`), `CheckInLog`.
  - Full CRUD viewsets for Events, Tables, Guests, and CheckInLogs.
  - Public RSVP endpoints for guests (`/api/events/rsvp/<qr_token>/` and `/confirm/`).
  - Concurrent-safe gate check-in endpoint (`POST /api/events/check-in/`) using database row-locking (`select_for_update`) to prevent double check-ins.
- **Documentation:**
  - `doc/API_DOCUMENTS.md` contains detailed API request/response specifications.
