# pool-of-things-backend

API, Geschäftslogik und Datenbank von **Pool of Things** – einer Open-Source-Plattform, auf der
Organisationen mandantenfähig Gegenstände verleihen (z. B. freie Lastenräder).
Außerdem liegt hier die **Plattform-Konfiguration des Servers** (`deploy/`).

| Repo | Inhalt |
|---|---|
| `pool-of-things-spec` | Spezifikation (Spec Kit) |
| `pool-of-things-backend` (hier) | API + DB + Server-Plattform (Caddy, Postgres, Backups, Deploy-Skript) |
| `pool-of-things-web` | Einbettbare Web-Komponente `<pool-of-things>` |
| `pool-of-things-app` | Mobile App für die Stakeholder-Rollen |
| `pool-of-things-agents` | Agentisches Setup (Claude-Code-Plugin `pot`) |

Alle Repos liegen lokal als Geschwister in einem Ordner (z. B. `pool-of-things-workspace/`).

## Aufbau

```
main.py, Dockerfile   PLATZHALTER-Backend (nur GET /api/health mit DB-Check) bis zur Stack-Entscheidung
deploy/
├── compose.yml       Produktions-Stack: caddy, web, backend, db, db-backup
├── Caddyfile         HTTPS + Routing: /api/* → backend, Rest → web
├── deploy.sh         Wird von den Deploy-Actions aller Repos auf dem Server aufgerufen
├── server-bootstrap.sh  Einmalige Server-Einrichtung
├── compose.local.yml + local.env   Lokale Entwicklung
└── .env.example      Vorlage für /opt/pool-of-things/.env
```

## Lokal starten

```bash
docker compose -f deploy/compose.yml -f deploy/compose.local.yml --env-file deploy/local.env up --build
open http://localhost:8080
```
Baut auch `../pool-of-things-web` mit. Nur Backend: `… up --build caddy backend db`.

## Wie das Deployment über mehrere Repos funktioniert

```
pool-of-things-backend  ──merge→ build pot-backend ──┐   scp compose.yml, Caddyfile, deploy.sh
pool-of-things-web      ──merge→ build pot-web ──────┤
                                                     ▼
                         Server: /opt/pool-of-things/deploy.sh <komponente> <sha>
                           • schreibt <KOMPONENTE>_TAG in versions.env
                           • startet nur die Dienste dieser Komponente neu
                           • Lock verhindert parallele Deploys
```

- **Backend** deployt `caddy`, `db`, `db-backup`, `backend` und bringt die Plattform-Dateien mit.
- **Web** deployt nur `web`. Voraussetzung: Backend wurde mindestens einmal deployt.
- **App** wird nicht auf den Server deployt (Stores bzw. PWA).
- Jede Komponente hat ihren eigenen Tag → unabhängige Releases und Rollbacks.

Rollback: in GitHub die Action „Deploy“ des betroffenen Repos auf einem älteren Commit starten,
oder auf dem Server `/opt/pool-of-things/deploy.sh backend <alter-sha>`.

**Wichtig bei API-Änderungen:** Backend und Web werden unabhängig deployt. API-Änderungen müssen
daher abwärtskompatibel sein (erst Backend mit neuer + alter API, dann Web, dann Altes entfernen).

## Einrichtung (einmalig)

### 1. DNS
A-Record (und ggf. AAAA) für z. B. `app.<deine-domain>` auf die Server-IP.

### 2. Deploy-Key erzeugen (lokal)
```bash
ssh-keygen -t ed25519 -N "" -C github-actions-deploy -f ~/.ssh/pool_of_things_deploy
```

### 3. Server vorbereiten
```bash
scp deploy/server-bootstrap.sh hetzner_server:/root/
ssh hetzner_server "bash /root/server-bootstrap.sh '$(cat ~/.ssh/pool_of_things_deploy.pub)'"
```
Danach `/opt/pool-of-things/.env` nach Vorlage `deploy/.env.example` anlegen (das Skript zeigt den Befehl).

### 4. GitHub konfigurieren – in `pool-of-things-backend` **und** `pool-of-things-web`
(Settings → Environments → `production`; liegen die Repos in einer GitHub-Organisation,
können Secrets/Variablen einmal auf Organisationsebene angelegt werden.)
- **Secrets:**
  - `DEPLOY_HOST` – IP des Servers
  - `DEPLOY_SSH_KEY` – Inhalt von `~/.ssh/pool_of_things_deploy`
  - `DEPLOY_KNOWN_HOSTS` – Ausgabe von `ssh-keyscan -t ed25519 <server-ip>`
- **Variable:** `SITE_ADDRESS` – z. B. `app.<deine-domain>`
- **Branch protection** für `main`: PR + grüner CI-Check erforderlich.

### 5. Erster Deploy
Zuerst **Backend** (bringt `deploy.sh` und Plattform auf den Server), dann **Web**.
Nach dem ersten Push: die Packages `pot-backend` und `pot-web` unter GitHub → Packages auf
*public* stellen (Open Source; erspart Registry-Logins beim Pull).
