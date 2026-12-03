#!/bin/sh
# Wird von den Deploy-Actions aller Repos auf dem Server aufgerufen:
#
#   /opt/pool-of-things/deploy.sh backend <git-sha>
#   /opt/pool-of-things/deploy.sh web     <git-sha>
#
# Merkt sich den Tag pro Komponente in versions.env und startet nur die Dienste
# dieser Komponente neu. Ein Lock verhindert, dass zwei Repos gleichzeitig deployen.
set -eu

COMPONENT="${1:?Komponente fehlt (backend|web)}"
TAG="${2:?Tag fehlt}"

cd /opt/pool-of-things

case "$COMPONENT" in
  backend) SERVICES="caddy db db-backup backend" ;;
  web)     SERVICES="web" ;;
  *) echo "Unbekannte Komponente: $COMPONENT" >&2; exit 2 ;;
esac

exec 9>.deploy.lock
flock 9

VAR="$(echo "$COMPONENT" | tr '[:lower:]' '[:upper:]')_TAG"
touch versions.env
grep -v "^${VAR}=" versions.env > versions.env.tmp || true
echo "${VAR}=${TAG}" >> versions.env.tmp
mv versions.env.tmp versions.env

DC="docker compose --env-file .env --env-file versions.env"
$DC pull "$COMPONENT"
# shellcheck disable=SC2086
$DC up -d --remove-orphans --wait --wait-timeout 120 $SERVICES

if [ "$COMPONENT" = backend ]; then
  # Caddyfile ist ein Bind-Mount – Änderungen brauchen ein Reload.
  $DC exec -T caddy caddy reload --config /etc/caddy/Caddyfile
fi

docker image prune -f >/dev/null
echo "deployed $COMPONENT @ $TAG"
