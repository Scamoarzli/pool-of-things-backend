#!/usr/bin/env bash
# Einmalige Einrichtung des Hetzner-Servers (Ubuntu/Debian). Als root ausführen:
#
#   scp deploy/server-bootstrap.sh hetzner_server:/root/
#   ssh hetzner_server 'bash /root/server-bootstrap.sh "<public key der GitHub Action>"'
#
# Macht:
#   - Docker Engine + Compose-Plugin installieren
#   - Benutzer "deploy" (nur Docker-Rechte) mit dem Deploy-SSH-Key anlegen
#   - Firewall: nur 22, 80, 443
#   - /opt/pool-of-things anlegen
# Idempotent – kann gefahrlos erneut ausgeführt werden.
set -euo pipefail

DEPLOY_PUBKEY="${1:?Aufruf: $0 \"ssh-ed25519 AAAA... github-actions-deploy\"}"
APP_DIR=/opt/pool-of-things

if ! command -v docker >/dev/null; then
  curl -fsSL https://get.docker.com | sh
fi
systemctl enable --now docker

if ! id deploy >/dev/null 2>&1; then
  useradd --create-home --shell /bin/bash deploy
fi
usermod -aG docker deploy
install -d -m 700 -o deploy -g deploy /home/deploy/.ssh
touch /home/deploy/.ssh/authorized_keys
grep -qxF "$DEPLOY_PUBKEY" /home/deploy/.ssh/authorized_keys || echo "$DEPLOY_PUBKEY" >> /home/deploy/.ssh/authorized_keys
chown deploy:deploy /home/deploy/.ssh/authorized_keys
chmod 600 /home/deploy/.ssh/authorized_keys

install -d -m 750 -o deploy -g deploy "$APP_DIR" "$APP_DIR/backups"

if command -v ufw >/dev/null || apt-get install -y ufw; then
  ufw allow 22/tcp
  ufw allow 80/tcp
  ufw allow 443/tcp
  ufw allow 443/udp
  ufw --force enable
fi
# Hinweis: Docker veröffentlicht Ports an ufw vorbei. Deshalb veröffentlicht compose.yml
# nur Caddy (80/443); Postgres ist nur im internen Docker-Netz erreichbar.

if [ ! -f "$APP_DIR/.env" ]; then
  cat <<EOF

>>> Noch zu tun: $APP_DIR/.env anlegen (Vorlage: deploy/.env.example), z. B.:
    sudo -u deploy tee $APP_DIR/.env >/dev/null <<'ENV'
SITE_ADDRESS=app.deine-domain.de
ACME_EMAIL=du@deine-domain.de
POSTGRES_PASSWORD=$(openssl rand -base64 32 | tr -d '/+=' | cut -c1-32)
ENV
    chmod 600 $APP_DIR/.env
EOF
fi
echo "Bootstrap fertig."
