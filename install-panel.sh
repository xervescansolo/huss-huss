#!/bin/bash
# Temporary Pterodactyl Panel test for GitHub Codespaces (v4 - Docker, no PHP bugs)
set -e
echo "=== Checking Docker ==="
docker --version
mkdir -p ~/ptero-docker && cd ~/ptero-docker
if [ -n "$CODESPACE_NAME" ]; then APPURL="https://${CODESPACE_NAME}-8000.${GITHUB_CODESPACES_PORT_FORWARDING_DOMAIN:-app.github.dev}"; else APPURL="http://localhost:8000"; fi
echo "Panel URL: $APPURL"
export APPURL
printf '[client]\nskip-ssl\n' > my.cnf
cat > docker-compose.yml <<'YAML'
services:
  database:
    image: mariadb:10.5
    restart: unless-stopped
    command: --default-authentication-plugin=mysql_native_password
    environment:
      MYSQL_DATABASE: panel
      MYSQL_USER: pterodactyl
      MYSQL_PASSWORD: testpass123
      MYSQL_ROOT_PASSWORD: rootpass123
    volumes:
      - db_data:/var/lib/mysql
  cache:
    image: redis:alpine
    restart: unless-stopped
  panel:
    image: ghcr.io/pterodactyl/panel:latest
    restart: unless-stopped
    ports:
      - "8000:80"
    links:
      - database
      - cache
    environment:
      APP_URL: ${APPURL}
      APP_TIMEZONE: Asia/Dhaka
      APP_SERVICE_AUTHOR: test@test.com
      RECAPTCHA_ENABLED: "false"
      TRUSTED_PROXIES: "*"
      SESSION_SECURE_COOKIE: "false"
      DB_HOST: database
      DB_PORT: 3306
      DB_DATABASE: panel
      DB_USERNAME: pterodactyl
      DB_PASSWORD: testpass123
      DB_SSL_MODE: "DISABLED"
      MYSQL_ATTR_SSL_VERIFY_SERVER_CERT: "false"
      CACHE_DRIVER: redis
      SESSION_DRIVER: redis
      QUEUE_DRIVER: redis
      REDIS_HOST: cache
      REDIS_PASSWORD: ""
      REDIS_PORT: 6379
    volumes:
      - panel_var:/app/var
      - panel_etc:/etc/pterodactyl
      - panel_logs:/app/storage/logs
      - ./my.cnf:/etc/my.cnf:ro
volumes:
  db_data:
  panel_var:
  panel_etc:
  panel_logs:
YAML
echo "=== Starting panel (first time 3-5 min) ==="
docker compose up -d
echo "=== Waiting for panel ==="
for i in $(seq 1 30); do
  if curl -s -o /dev/null http://localhost:8000; then echo "Panel is up"; break; fi
  sleep 10; echo "waiting... $i"
done
echo "=== Running migrations ==="
docker compose exec -T panel php artisan migrate --seed --force || true
echo "=== Creating admin user ==="
docker compose exec -T panel php artisan p:user:make --email=admin@test.com --username=admin --name-first=Nyxora --name-last=Admin --password=admin12345 --admin=1 || true
echo ""
echo "=== DONE ==="
echo "Open the forwarded port 8000 link Codespaces shows you."
echo "Login: admin@test.com / admin12345"
