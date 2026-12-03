"""PLATZHALTER-Backend.

Existiert nur, damit die Deploy-Pipeline (Build → Registry → Server → DB) von Anfang an
Ende-zu-Ende getestet werden kann. Wird durch das echte Backend ersetzt, sobald der
Tech-Stack in pool-of-things-spec entschieden ist.

Endpunkte:
  GET /api/health  -> {"status": "ok", "db": "ok"|"error", "version": "<git sha>"}
"""

import json
import os
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

import psycopg

DATABASE_URL = os.environ.get("DATABASE_URL", "")
VERSION = os.environ.get("APP_VERSION", "dev")


def db_status() -> str:
    try:
        with psycopg.connect(DATABASE_URL, connect_timeout=3) as conn:
            conn.execute("SELECT 1")
        return "ok"
    except Exception:
        return "error"


class Handler(BaseHTTPRequestHandler):
    def do_GET(self):
        if self.path.rstrip("/") == "/api/health":
            db = db_status()
            body = json.dumps({"status": "ok", "db": db, "version": VERSION}).encode()
            self.send_response(200 if db == "ok" else 503)
            self.send_header("Content-Type", "application/json")
            self.send_header("Content-Length", str(len(body)))
            self.end_headers()
            self.wfile.write(body)
        else:
            self.send_error(404)

    def log_message(self, fmt, *args):
        print(fmt % args, flush=True)


if __name__ == "__main__":
    port = int(os.environ.get("PORT", "8000"))
    print(f"placeholder backend {VERSION} listening on :{port}", flush=True)
    ThreadingHTTPServer(("0.0.0.0", port), Handler).serve_forever()
