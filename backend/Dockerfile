FROM python:3.12-slim-bookworm

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PIP_DEFAULT_TIMEOUT=100

WORKDIR /app

# Install system dependencies (including postgresql-client, libraqm/harfbuzz/fribidi for Arabic shaping, libzbar0 for QR tests)
RUN apt-get update && \
    apt-get install -y --no-install-recommends \
    build-essential \
    libpq-dev \
    postgresql-client \
    libraqm0 \
    libfribidi0 \
    libharfbuzz0b \
    libzbar0 \
    && rm -rf /var/lib/apt/lists/*

# Install Python dependencies
# Touch requirements.txt in case it doesn't exist yet to prevent docker build errors
RUN touch requirements.txt
COPY requirements.txt ./
RUN pip install --no-cache-dir -r requirements.txt

# Copy application source code and entrypoint.
# Keep entrypoint outside /app so docker-compose bind-mounts of ./app do not hide it.
COPY ./app /app
COPY .env /app/.env
COPY entrypoint.sh /entrypoint.sh
COPY migrate_entrypoint.sh /migrate_entrypoint.sh
RUN sed -i 's/\r$//' /entrypoint.sh /migrate_entrypoint.sh && \
    chmod +x /entrypoint.sh /migrate_entrypoint.sh

EXPOSE 8000
ENTRYPOINT ["/entrypoint.sh"]
CMD ["python", "manage.py", "runserver", "0.0.0.0:8000"]
