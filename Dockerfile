# syntax=docker/dockerfile:1

FROM python:3.12-slim AS runtime

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PIP_NO_CACHE_DIR=1 \
    PIP_DISABLE_PIP_VERSION_CHECK=1 \
    PORT=8000

WORKDIR /app

# Install production dependencies only (no dev/test packages).
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

# Copy only application source code.
COPY app ./app

# Create and switch to an unprivileged non-root user.
RUN addgroup --system promptshield \
    && adduser --system --ingroup promptshield --no-create-home promptshield \
    && chown -R promptshield:promptshield /app

USER promptshield

EXPOSE 8000

HEALTHCHECK --interval=30s --timeout=5s --start-period=10s --retries=3 \
    CMD python -c "import os, urllib.request; port = os.environ.get('PORT', '8000'); urllib.request.urlopen(f'http://127.0.0.1:{port}/health', timeout=3)"

CMD ["sh", "-c", "uvicorn app.main:app --host 0.0.0.0 --port ${PORT:-8000} --proxy-headers --forwarded-allow-ips='*'"]
