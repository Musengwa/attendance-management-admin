FROM python:3.12-slim

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1

WORKDIR /app

# Install dependencies first so Docker caches this layer
COPY dashboard/requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt \
    && pip install --no-cache-dir gunicorn whitenoise

# Copy the Django project only (recognition/ is legacy and not needed)
COPY dashboard/ .
# Compiled contract ABI used by attendance/services/chain.py
COPY bin/contracts/Attendance.json contracts/Attendance.json
ENV CONTRACT_ABI_PATH=contracts/Attendance.json

# Collect static files (stylesheet + fonts). Dummy values are for build time only.
RUN DJANGO_SECRET_KEY=build-only DJANGO_DEBUG=false python manage.py collectstatic --noinput

# Run as a non-root user
RUN useradd -m appuser && chown -R appuser /app
USER appuser

EXPOSE 8000

# Render sets $PORT; fall back to 8000 locally
CMD ["sh", "-c", "python manage.py migrate --noinput && gunicorn config.wsgi:application --bind 0.0.0.0:${PORT:-8000} --workers 2"]