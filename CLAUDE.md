# pool-of-things-backend – Hinweise für Claude

- Spezifikation: `../pool-of-things-spec` (Quelle der Wahrheit). Vor fachlichen Änderungen Constitution
  (`../pool-of-things-spec/.specify/memory/constitution.md`) und passendes Feature unter `../pool-of-things-spec/specs/` lesen.
- Features werden mit `/pot:implement <feature>` umgesetzt. Keine fachlichen Features ohne Spec.
- Geschwister-Repos: `../pool-of-things-web` (Web-Komponente), `../pool-of-things-app` (Mobile App).
- `main.py`/`Dockerfile` sind ein **Platzhalter**, bis der Stack im ersten Feature entschieden ist.
  Das echte Backend muss `GET /api/health` → `{"status","db","version"}` (version = Git-SHA aus `APP_VERSION`)
  beibehalten – der Deploy-Smoke-Test hängt daran.
- `deploy/` gehört der ganzen Plattform. Änderungen an `compose.yml`, `Caddyfile` oder `deploy.sh`
  betreffen auch das Web-Repo – Komponenten-Namen (`backend`, `web`) und Tag-Variablen (`BACKEND_TAG`, `WEB_TAG`) stabil halten.
- API-Änderungen abwärtskompatibel gestalten: Backend und Web werden unabhängig deployt.
- Mandantentrennung: Jede Änderung an Datenzugriff/API → Agent `tenant-isolation-reviewer`.
- Lokal: `docker compose -f deploy/compose.yml -f deploy/compose.local.yml --env-file deploy/local.env up --build` → http://localhost:8080
- Merge auf `main` deployt automatisch auf Produktion.
