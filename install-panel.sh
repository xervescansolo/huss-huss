#!/bin/bash
# Temporary Pterodactyl Panel test install for GitHub Codespaces (v3)
set -e
echo "=== Installing PHP extensions + MariaDB + Redis ==="
sudo apt-get update -y
sudo apt-get install -y php8.4-{gd,mysql,mbstring,bcmath,xml,curl,zip,intl} mariadb-server redis-server unzip || true
sudo apt-get install -y php-{gd,mysql,mbstring,bcmath,xml,curl,zip,intl} mariadb-server redis-server unzip || true
php -m | grep -i sodium || echo "sodium check done"
echo "=== Starting MariaDB + Redis ==="
sudo service mariadb start || true
sudo service redis-server start || redis-server --daemonize yes || true
sleep 3
echo "=== Creating database ==="
sudo mysql -e "CREATE DATABASE IF NOT EXISTS panel; CREATE USER IF NOT EXISTS 'pterodactyl'@'127.0.0.1' IDENTIFIED BY 'testpass123'; GRANT ALL PRIVILEGES ON panel.* TO 'pterodactyl'@'127.0.0.1'; FLUSH PRIVILEGES;"
echo "=== Downloading Pterodactyl Panel ==="
mkdir -p ~/pterodactyl && cd ~/pterodactyl
if [ ! -f artisan ]; then
  curl -Lo panel.tar.gz https://github.com/pterodactyl/panel/releases/latest/download/panel.tar.gz
  tar -xzvf panel.tar.gz
fi
chmod -R 755 storage/* bootstrap/cache
[ -f .env ] || cp .env.example .env
composer install --no-dev --optimize-autoloader --ignore-platform-req=ext-sodium
php artisan key:generate --force
php artisan p:environment:setup --author=test@test.com --url=http://localhost:8000 --timezone=Asia/Dhaka --cache=redis --session=redis --queue=redis --redis-host=127.0.0.1 --redis-pass= --redis-port=6379
php artisan p:environment:database --host=127.0.0.1 --port=3306 --database=panel --username=pterodactyl --password=testpass123
php artisan migrate --seed --force
echo "=== Creating admin user ==="
php artisan p:user:make --email=admin@test.com --username=admin --name-first=Nyxora --name-last=Admin --password=admin12345 --admin=1 || true
echo ""
echo "=== DONE ==="
echo "Run: cd ~/pterodactyl && php artisan serve --host=0.0.0.0 --port=8000"
echo "Login: admin@test.com / admin12345"
