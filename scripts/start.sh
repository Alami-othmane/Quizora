#!/usr/bin/env sh
set -eu
cd "$(dirname "$0")/.."

if [ ! -e .env ]; then
  umask 077
  postgres_password=$(openssl rand -hex 32)
  jwt_secret=$(openssl rand -hex 48)
  cat > .env <<EOF
POSTGRES_DB=quizora
POSTGRES_USER=quizora
POSTGRES_PASSWORD=$postgres_password
QUIZORA_JWT_SECRET=$jwt_secret
QUIZORA_WEB_PORT=8080
QUIZORA_ALLOWED_ORIGINS=http://localhost:8080,http://127.0.0.1:8080
QUIZORA_DEMO_PASSWORD=
EOF
fi

if [ "${1:-}" = "--prebuilt-web" ]; then
  (cd frontend && flutter pub get --enforce-lockfile && flutter build web --release --no-pub --no-web-resources-cdn)
  set -- -f compose.yaml -f compose.prebuilt.yaml
else
  set --
fi

docker compose "$@" up --build --wait
printf '%s\n' 'Quizora est prêt. Utilisez le port Web défini dans .env.'
