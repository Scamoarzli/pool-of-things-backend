# PLATZHALTER – wird mit der Stack-Entscheidung ersetzt.
FROM python:3.13-slim

RUN pip install --no-cache-dir "psycopg[binary]==3.2.*" \
    && useradd --create-home --uid 10001 app

WORKDIR /app
COPY main.py .

ARG APP_VERSION=dev
ENV APP_VERSION=${APP_VERSION} PORT=8000
USER app
EXPOSE 8000

HEALTHCHECK --interval=30s --timeout=5s --start-period=10s \
  CMD python -c "import urllib.request,sys; sys.exit(0 if urllib.request.urlopen('http://localhost:8000/api/health').status==200 else 1)"

CMD ["python", "main.py"]
