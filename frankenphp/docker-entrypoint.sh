#!/usr/bin/env bash
set -e

# Se não existir um Laravel no bind mount, cria
if [ ! -f "/app/artisan" ]; then
  echo ">> Nenhum Laravel encontrado em /app. Criando com create-project..."
  composer create-project --prefer-dist laravel/laravel /app
  cp /app/.env.example /app/.env || true
  php /app/artisan key:generate --force || true
fi

# Instala dependências do composer (no container)
if [ -f "/app/composer.json" ]; then
  echo ">> composer install (pode demorar na primeira vez)..."
  composer install --prefer-dist --no-interaction --no-progress
fi

# Link de storage e permissões
php /app/artisan storage:link || true
chown -R www-data:www-data /app/storage /app/bootstrap/cache || true
chmod -R ug+rw /app/storage /app/bootstrap/cache || true

exec "$@"
